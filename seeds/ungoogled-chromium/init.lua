m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "ungoogled-chromium.svg" },
   { type = "entry", basename = "ungoogled-chromium.desktop", exec = "ungoogled-chromium.AppImage" },
}

function m.fetch (id)
   assert_cmd("curl")

   local v_arch = { x86_64 = "64bit", aarch64 = "arm64" }
   if not v_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end

   local v_api_url
   v_api_url = "https://api.github.com/repos/ungoogled-software"
   v_api_url = v_api_url .."/ungoogled-chromium/releases"

   local f, api_ret, obj
   f = io.popen(leaf.github_curl_cmdl(v_api_url))
   api_ret = f:read("a")
   f:close()
   obj = json_decode(api_ret)
   if not obj then
      io.stderr:write(string.format("[error] invalid api return: %s\n", v_api_url))
      return false
   end

   local remote_vers = {}
   for _, o in ipairs(obj) do
      if o.tag_name then
         table.insert(remote_vers, o.tag_name)
      end
   end

   v_api_url = "https://api.github.com/repos/ungoogled-software"
   v_api_url = v_api_url .. "/ungoogled-chromium-binaries"
   v_api_url = v_api_url .. "/contents/config/platforms/appimage/" .. v_arch[cpu_arch]

   f = io.popen(leaf.github_curl_cmdl(v_api_url))
   api_ret = f:read("a")
   f:close()
   obj = json_decode(api_ret)
   if not obj then
      io.stderr:write(string.format("[error] invalid api return: %s\n", v_api_url))
      return false
   end

   local remote_version
   for _, rv in ipairs(remote_vers) do
      for _, b in ipairs(obj) do
         if rv == b.name:gsub("%.ini", "") then
            remote_version = rv
            break
         end
      end
      if remote_version then
         break
      end
   end

   local dl_arch = { x86_64 = "x86_64", aarch64 = "arm64" }
   local download_name, download_url
   download_name = string.format(
      "ungoogled-chromium-%s-%s.AppImage",
      remote_version, dl_arch[cpu_arch]
   )
   download_url = "https://github.com/ungoogled-software"
   download_url = download_url .. "/ungoogled-chromium-portablelinux"
   download_url = download_url .. "/releases/download/%s/%s"
   download_url = string.format(download_url, remote_version, download_name)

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
      "[%s] website: https://ungoogled-software.github.io/ungoogled-chromium-binaries/\n", id
   ))
end

return m
