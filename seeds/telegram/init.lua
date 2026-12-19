m = {}

m.type = "app"

m.resources = {
}

function m.fetch (id)
   local db = load_db(id)
   if string.len(db.remote_version) > 0 then
      return true
   end
   db.remote_version = "0"
   db.download_name = "tsetup.tar.xz"
   db.download_url = "https://telegram.org/dl/desktop/linux"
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
      "[%s] enable desktop entry by manually starting app\n", id
   ))
end

return m
