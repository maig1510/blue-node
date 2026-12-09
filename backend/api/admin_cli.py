"""blue-node-admin: accounts, managed from the server itself.

Whoever can run this has the server's shell, which is more than any account
in the app has: it is how the first editor is made, how a forgotten password
is reset, and the way out when an account was taken over. It talks to the
database directly and has no network sign-in of its own, so there is nothing
here to steal from outside.

    podman compose exec api blue-node-admin --help

A password is never a command-line argument - it would stay in the shell's
history and show in `ps`. It is asked for twice on the terminal, or read
from standard input with --password-stdin.
"""

import argparse
import getpass
import sys

import psycopg

import auth
import db

ROLES = ("editor", "viewer")


class CliError(Exception):
    """A failure to report in one line, without a traceback."""


# ---- helpers ---------------------------------------------------------------


def read_password(from_stdin: bool) -> str:
    if from_stdin:
        password = sys.stdin.readline().rstrip("\r\n")
    else:
        password = getpass.getpass("Password: ")
        if getpass.getpass("Password again: ") != password:
            raise CliError("the passwords do not match")
    problem = auth.password_problem(password)
    if problem:
        raise CliError(problem)
    return password


def find_user(cur, username: str) -> dict:
    cur.execute(
        "SELECT id, username, role, disabled FROM users WHERE lower(username) = lower(%s)",
        (username,),
    )
    user = cur.fetchone()
    if user is None:
        raise CliError(f"no user named {username!r}")
    return user


def revoke_tokens(cur, user_id: int) -> int:
    cur.execute("DELETE FROM api_tokens WHERE user_id = %s", (user_id,))
    return cur.rowcount


def signed_out(count: int) -> str:
    return f"{count} signed-in app{'' if count == 1 else 's'} signed out"


# ---- commands ----------------------------------------------------------------


def create_user(cur, args) -> str:
    problem = auth.username_problem(args.username)
    if problem:
        raise CliError(problem)
    cur.execute("SELECT 1 FROM users WHERE lower(username) = lower(%s)", (args.username,))
    if cur.fetchone():
        raise CliError(f"a user named {args.username!r} already exists")
    password = read_password(args.password_stdin)
    cur.execute(
        "INSERT INTO users (username, password_hash, role) VALUES (%s, %s, %s)",
        (args.username, auth.hash_password(password), args.role),
    )
    return f"created {args.role} {args.username!r}"


def list_users(cur, args) -> str:
    cur.execute(
        """
        SELECT u.username, u.role, u.disabled, u.created_at,
               count(t.id) AS apps, max(t.last_used_at) AS last_used_at
        FROM users u LEFT JOIN api_tokens t ON t.user_id = u.id
        GROUP BY u.id ORDER BY lower(u.username)
        """
    )
    users = cur.fetchall()
    if args.quiet:
        return "\n".join(u["username"] for u in users)
    if not users:
        return "no users yet - create the first editor with: blue-node-admin create-user <name> --role editor"

    def when(moment):
        return moment.strftime("%Y-%m-%d %H:%M") if moment else "-"

    rows = [("USERNAME", "ROLE", "STATUS", "APPS", "LAST USED", "CREATED")]
    rows += [
        (u["username"], u["role"], "disabled" if u["disabled"] else "active",
         str(u["apps"]), when(u["last_used_at"]), when(u["created_at"]))
        for u in users
    ]
    widths = [max(len(row[i]) for row in rows) for i in range(len(rows[0]))]
    return "\n".join("  ".join(cell.ljust(w) for cell, w in zip(row, widths)).rstrip() for row in rows)


def set_role(cur, args) -> str:
    user = find_user(cur, args.username)
    cur.execute("UPDATE users SET role = %s WHERE id = %s", (args.role, user["id"]))
    # The role is read on every request, so no token has to go.
    return f"{user['username']!r} is now {args.role}"


def reset_password(cur, args) -> str:
    user = find_user(cur, args.username)
    password = read_password(args.password_stdin)
    cur.execute("UPDATE users SET password_hash = %s WHERE id = %s",
                (auth.hash_password(password), user["id"]))
    # Whoever knew the old password may have signed in with it.
    count = revoke_tokens(cur, user["id"])
    return f"new password for {user['username']!r}, {signed_out(count)}"


def disable(cur, args) -> str:
    user = find_user(cur, args.username)
    cur.execute("UPDATE users SET disabled = true WHERE id = %s", (user["id"],))
    count = revoke_tokens(cur, user["id"])
    return f"disabled {user['username']!r}, {signed_out(count)}"


def enable(cur, args) -> str:
    user = find_user(cur, args.username)
    cur.execute("UPDATE users SET disabled = false WHERE id = %s", (user["id"],))
    return f"enabled {user['username']!r}"


def delete_user(cur, args) -> str:
    user = find_user(cur, args.username)
    if not args.yes:
        answer = input(f"Delete {user['username']!r} for good? Type the username to confirm: ")
        if answer.strip().lower() != user["username"].lower():
            raise CliError("not deleted")
    # Its tokens go with it (ON DELETE CASCADE).
    cur.execute("DELETE FROM users WHERE id = %s", (user["id"],))
    return f"deleted {user['username']!r}"


def revoke(cur, args) -> str:
    if args.all:
        cur.execute("DELETE FROM api_tokens")
        return f"everyone signed out: {signed_out(cur.rowcount)}"
    user = find_user(cur, args.username)
    return f"{user['username']!r}: {signed_out(revoke_tokens(cur, user['id']))}"


# ---- command line ------------------------------------------------------------


def parser() -> argparse.ArgumentParser:
    cli = argparse.ArgumentParser(
        prog="blue-node-admin",
        description="Manage blue-node accounts from the server.",
    )
    commands = cli.add_subparsers(dest="command", required=True, metavar="COMMAND")

    def command(name, func, help):
        sub = commands.add_parser(name, help=help, description=help)
        sub.set_defaults(func=func)
        return sub

    def password_stdin(sub):
        sub.add_argument("--password-stdin", action="store_true",
                         help="read the password from standard input instead of asking")

    sub = command("create-user", create_user, "create an account")
    sub.add_argument("username")
    sub.add_argument("--role", choices=ROLES, required=True)
    password_stdin(sub)

    sub = command("list-users", list_users, "list the accounts")
    sub.add_argument("-q", "--quiet", action="store_true", help="only the usernames, one per line")

    sub = command("set-role", set_role, "make an account an editor or a viewer")
    sub.add_argument("username")
    sub.add_argument("role", choices=ROLES)

    sub = command("reset-password", reset_password,
                  "set a new password and sign the account out everywhere")
    sub.add_argument("username")
    password_stdin(sub)

    sub = command("disable", disable, "block an account from signing in and sign it out everywhere")
    sub.add_argument("username")

    sub = command("enable", enable, "let a disabled account sign in again")
    sub.add_argument("username")

    sub = command("delete-user", delete_user, "delete an account for good")
    sub.add_argument("username")
    sub.add_argument("-y", "--yes", action="store_true", help="do not ask for confirmation")

    sub = command("revoke-tokens", revoke, "sign an account, or everyone, out of every app")
    who = sub.add_mutually_exclusive_group(required=True)
    who.add_argument("username", nargs="?")
    who.add_argument("--all", action="store_true", help="every account")

    return cli


def main(argv: list[str] | None = None) -> int:
    args = parser().parse_args(argv)
    try:
        # One transaction per command: it either happens whole or not at all.
        with db.connect() as conn, conn.cursor() as cur:
            message = args.func(cur, args)
    except CliError as exc:
        print(f"blue-node-admin: {exc}", file=sys.stderr)
        return 1
    except psycopg.OperationalError as exc:
        print(f"blue-node-admin: cannot reach the database: {exc}", file=sys.stderr)
        return 1
    except KeyboardInterrupt:
        print(file=sys.stderr)
        return 130
    if message:
        print(message)
    return 0


if __name__ == "__main__":
    sys.exit(main())
