m = {}

m.type = "app"

m.resources = {
   { type = "copylink", basename = "open-terminal-here.sh" },
   { type = "entry", basename = "open-terminal-here.desktop", exec = "open-terminal-here.sh" },
   { type = "link", basename = "xdg-terminal-exec", exec = "open-terminal-here.sh" },
}

function m.fetch (id)
   local db = load_db(id)
   db.remote_version = "0"
   db.local_version = "0"
   return save_db(id, db)
end

function m.pull (id)
   return true
end

function m.unpack (id)
   return true
end

function m.info (id)
   io.write(string.format(
      "[%s] open terminal from file manager context menu\n", id
   ))
end

return m
