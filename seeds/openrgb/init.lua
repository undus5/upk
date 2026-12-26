m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "openrgb.png" },
   { type = "entry", basename = "openrgb.desktop", exec = "openrgb.AppImage" },
   { type = "copylink", basename = "openrgb-init.sh" },
}

function m.fetch_github_release (github_repo, dlname_tpl)
   local api_url
   api_url = "https://api.github.com/repos/%s/releases"
   api_url = string.format(api_url, github_repo)

   local cmdl, f, api_ret, obj
   cmdl = leaf.github_curl_cmdl(api_url)
   f = io.popen(cmdl)
   api_ret = f:read("a")
   f:close()
   obj = json_decode(api_ret)
   if not obj then
      io.stderr:write(string.format("[error] invalid api return: %s\n", api_url))
      return false
   end

   local releases = obj
   if not releases then
      return false
   end

   if not dlname_tpl then
      return releases[1].tag_name
   end

   local v_tag_pattern = "release_%d%.%d"
   local v_digit_pattern = "%d%.%d"
   local dlname_pattern = dlname_tpl:gsub("([%-%.])", "%%%1")
   local pattern_left = dlname_pattern:match("^%g+" .. leaf.vmark)
   local pattern_right = dlname_pattern:match(leaf.vmark .. "%g+$")
   if pattern_left then
      pattern_right = dlname_pattern:sub(string.len(pattern_left)+1)
      pattern_left = pattern_left:gsub(leaf.vmark, "")
      dlname_pattern = pattern_left .. v_digit_pattern .. pattern_right
   end

   local remote_version, v_digits, download_url, download_name
   for _, r in ipairs(releases) do
      remote_version = r.tag_name:match(v_tag_pattern)
      for _, a in ipairs(r.assets) do
         if a.name:match(dlname_pattern) then
            download_name = a.name
            download_url = a.browser_download_url
            break
         end
      end
      if remote_version and download_url then
         break
      end
   end

   return remote_version, download_name, download_url
end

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
   local v, n, u = m.fetch_github_release(github_repo, dlname_tpl)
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
