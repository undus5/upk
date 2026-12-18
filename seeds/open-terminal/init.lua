m = {}

m.type = "app"

m.resources = {
   { type = "copylink", basename = "open-terminal-here.sh" },
   { type = "link", basename = "xdg-terminal-exec", exec = "open-terminal-here.sh" },
   { type = "entry", basename = "open-terminal-here.desktop", exec = "open-terminal-here.sh" },
}

function m.fetch (id)
   local db = load_db(id)
   db.local_version = "locked"
   return save_db(id, db)
end

function m.pull (id)
   return false
end

function m.unpack (id)
   return false
end

function m.info (id)
   io.write(string.format(
      "[%s] open terminal from file manager context menu\n", id
   ))
end

return m
