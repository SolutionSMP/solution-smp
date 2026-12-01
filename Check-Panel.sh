#!/usr/bin/env bash
# Drift Auth - Panel check. Run as root:  bash Check-Panel.sh [/var/www/pterodactyl] [web-user]
# Reads only. It never changes anything; it prints the commands that would fix what it finds.
P="${1:-/var/www/pterodactyl}"
U="${2:-www-data}"
bad=0
say() { printf '%s\n' "$*"; }
fail() { say "  [PROBLEM] $*"; bad=1; }
ok() { say "  [ok] $*"; }

[ -f "$P/artisan" ] || { say "No Panel found at $P. Pass the Panel folder as the first argument."; exit 1; }
id "$U" >/dev/null 2>&1 || { say "User '$U' does not exist. Pass your web server user as the second argument (for example nginx)."; exit 1; }

say "Panel: $P   Web user: $U"
say
say "1. Folders the web user must be able to write"
for d in "$P" "$P/extensions" "$P/public/assets/extensions" "$P/storage" "$P/storage/logs" "$P/storage/framework/cache" "$P/bootstrap/cache"; do
  if [ ! -e "$d" ]; then fail "$d does not exist"; continue; fi
  if sudo -u "$U" test -w "$d" 2>/dev/null; then ok "$d"; else fail "$d is not writable by $U"; fi
done

say
say "2. Extension"
if ls "$P"/extensions 2>/dev/null | grep -q '^drift-auth$'; then ok "drift-auth is installed"; else say "  (drift-auth is not installed yet)"; fi

say
say "3. Newest Drift Auth / extension errors in the Panel log"
log="$(ls -t "$P"/storage/logs/*.log 2>/dev/null | head -n 1)"
if [ -n "$log" ]; then
  say "  log file: $log"
  grep -iE "drift|InvalidExtension|extension" "$log" | grep -E "ERROR|CRITICAL|Exception" | cut -c1-260 | tail -n 10
else
  say "  no log file in $P/storage/logs"
fi

say
if [ "$bad" -eq 1 ]; then
  say "Fix the folders above, then run the extension install again:"
  say "  chown $U:$U $P"
  say "  mkdir -p $P/extensions $P/public/assets/extensions $P/storage/logs $P/storage/framework/cache/data $P/storage/framework/sessions $P/storage/framework/views $P/bootstrap/cache"
  say "  chown -R $U:$U $P/extensions $P/public/assets/extensions $P/storage $P/bootstrap/cache"
  say "  chmod -R 775 $P/storage $P/bootstrap/cache"
else
  say "Everything checked looks fine."
fi
