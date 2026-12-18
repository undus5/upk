m = {}

desc = [[
[openrgb] 'openrgb' releases do not follow consistent pattern, need to install manually:
[openrgb] 1. download AppImage from: https://github.com/CalcProgrammer1/OpenRGB/releases/
[openrgb] 5. download '60-openrgb.rules', put into '/etc/udev/rules.d/'
[openrgb] 6. run 'udevadm control --reload-rules' and 'udevadm trigger'
]]

m.type = "app"

m.resources = {
   { type = "icon", basename = "openrgb.svg" },
   { type = "entry", basename = "openrgb.desktop", exec = "openrgb.AppImage" },
}

function m.fetch (id)
   local github_repo = "imputnet/helium-linux"
   local dl_arch = { x86_64 = "x86_64", aarch64 = "arm64" }
   if not dl_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end
   local dlname_tpl = string.format(
      "helium-%s-%s.AppImage",
      vmark, dl_arch[cpu_arch]
   )
   local v, n, u = leaf.fetch_github_release(github_repo, dlname_tpl)
   if not u then
      return false
   end
   local db = load_db(id)
   db.remote_version = v
   db.download_name = n
   db.download_url = u
   return save_db(id, db)
end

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
      "[%s] repo: https://github.com/CalcProgrammer1/OpenRGB\n", id
   ))
end

return m
