m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "eden.svg" },
   { type = "entry", basename = "eden.desktop", exec = "eden.AppImage" },
}

function m.fetch (id)
   local github_repo = "eden-emu/eden"
   local v_api_url = "https://git.eden-emu.dev/api/v1/repos/eden-emu/eden/releases"
   local dl_arch = { x86_64 = "amd64", aarch64 = "aarch64" }
   if not dl_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end
   local dlname_tpl = string.format(
      "Eden-Linux-v%s-%s-gcc-standard.AppImage",
      leaf.vmark, dl_arch[cpu_arch]
   )
   local v, n, u = leaf.fetch_github_release(
      github_repo, dlname_tpl, { api_url = v_api_url, std_curl = true }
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
      "[%s] repo: https://https://git.eden-emu.dev/eden-emu/eden\n", id
   ))
   io.write(string.format(
      "[%s] firmware: https://github.com/THZoria/NX_Firmware\n", id
   ))
end

return m
