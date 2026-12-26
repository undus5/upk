m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "openrgb.png" },
   { type = "entry", basename = "openrgb.desktop", exec = "openrgb.AppImage" },
   { type = "copylink", basename = "openrgb-init.sh" },
}

function m.fetch (id)
   local github_repo = "CalcProgrammer1/OpenRGB"
   local dl_arch = { x86_64 = "x86_64", aarch64 = "arm64" }
   if not dl_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end
   local dlname_tpl
   dlname_tpl = string.format(
      "OpenRGB_%%s_%s_%%s.AppImage",
      dl_arch[cpu_arch]
   )
   dlname_tpl = string.format(dlname_tpl, leaf.vmark, "[%d%l]+")
   local v, n, u = leaf.fetch_github_release(
      github_repo, dlname_tpl, { tag_pattern = "release_%d%.%d" }
   )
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
      "[%s] repo: https://github.com/CalcProgrammer1/OpenRGB\n", id
   ))
   io.write(string.format(
      "[%s] post installation steps:\n", id
   ))
   io.write(string.format(
      "[%s] 1. put '60-openrgb.rules' into '/etc/udev/rules.d/'\n", id
   ))
   io.write(string.format(
      "[%s] 2. run 'udevadm control --reload-rules && udevadm trigger'\n", id
   ))
end

return m
