m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "lichii.png" },
   { type = "entry", basename = "lichii.desktop", exec = "lichii.AppImage" },
}

function m.fetch (id)
   local github_repo = "zortos293/Lichii"
   local dl_arch = { x86_64 = "x86_64", aarch64 = "aarch64" }
   if not dl_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end
   local dlname_tpl = string.format(
      "lichii-linux-%s.AppImage",
      dl_arch[cpu_arch]
   )
   local v, n, u = leaf.fetch_github_release(
      github_repo, dlname_tpl, { tag_pattern = "^build%-[%d]+$" }
   )
   if not u then
      return false
   end
   local db = load_db(id)
   db.remote_version = v
   db.download_name = n
   db.download_url = u
   return save_db(id, db)
end

function m.pull (id)
   return leaf.pull_release(id)
end

function m.unpack (id)
   return leaf.unpack_release(id, leaf.copy_binary, "binary")
end

function m.info (id)
   io.write(string.format(
      "[%s] repo: https://github.com/zortos293/Lichii\n", id
   ))
   io.write(string.format(
      "[%s] firmware: https://github.com/THZoria/NX_Firmware\n", id
   ))
end

return m
