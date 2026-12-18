m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "android-studio.svg" },
   { type = "entry", basename = "android-studio.desktop", exec = "bin/studio" },
}

function m.fetch (id)
   local db = load_db(id)
   db.local_version = "0.0.0"
   db.remote_version = "0.0.0"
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
      "[studio] official website: https://developer.android.com/studio\n"
   ))
end

return m
