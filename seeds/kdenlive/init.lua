m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "kdenlive.svg" },
   { type = "entry", basename = "kdenlive.desktop", exec = "kdenlive.AppImage" },
}

function m.fetch (id)
   local dl_arch = { x86_64 = "x86_64", aarch64 = nil }
   if not dl_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end

   local base_url = "https://download.kde.org/stable/kdenlive"
   local pattern_v, pattern_h
   pattern_v = "[0-9]+\\.[0-9]+\\.*[0-9]*"
   pattern_h = string.format('href="%s', pattern_v)

   local cmdl
   cmdl = "curl -s %s | grep -Eo '%s' | grep -Eo '%s' | uniq"
   cmdl = string.format(cmdl, base_url .. "/", pattern_h, pattern_v)

   local versions, f
   versions = {}
   f = io.popen(cmdl)
   for l in f:lines() do
      table.insert(versions, l)
   end
   f:close()

   local version_out = "0.0.0.0"
   for _, v in ipairs(versions) do
      if leaf.compare_dot_version(v, version_out) then
         version_out = v
      end
   end

   local v_url = base_url .. "/" .. version_out .. "/linux/"
   pattern_v = "kdenlive-[0-9.]+-x86_64\\.AppImage"
   pattern_h = string.format('href="%s', pattern_v)
   cmdl = "curl -s %s | grep -Eo '%s' | grep -Eo '%s' | uniq | tail -n 1"
   cmdl = string.format(cmdl, v_url, pattern_h, pattern_v)

   local download_name
   versions = {}
   f = io.popen(cmdl)
   download_name = f:read("l")
   f:close()

   local version_in
   version_in = download_name:match("[0-9.]+")
   download_name = string.format(
      "kdenlive-%s-%s.AppImage", version_in, dl_arch[cpu_arch]
   )
   download_url = string.format(
      base_url .. "/%s/linux/%s", version_out, download_name
   )

   local remote_version = version_in

   local db = load_db(id)
   db.remote_version = remote_version
   db.download_name = download_name
   db.download_url = download_url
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
      "[%s] website: https://kdenlive.org\n", id
   ))
end

return m
