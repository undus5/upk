m = {}

m.type = "app"

m.resources = {
   { type = "copylink", basename = "aria2.sh" },
}

function m.fetch (id)
   local db = load_db(id)
   db.local_version = "0"
   db.remote_version = "0"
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
      "[%s] repo: https://github.com/aria2/aria2\n", id
   ))
end

return m
