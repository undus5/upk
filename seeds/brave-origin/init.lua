m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "brave-origin.svg" },
   { type = "entry", basename = "brave-origin.desktop", exec = "brave-origin" },
}

function m.fetch_github_release (dlname_tpl, api_url)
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

   local release = obj
   if not release then
      return false
   end

   local v_tag_pattern = "[%d%.]+[%-]?[%d]?"
   local dlname_pattern = dlname_tpl:gsub("([%-%.])", "%%%1")
   local pattern_left = dlname_pattern:match("^%g+" .. leaf.vmark)
   local pattern_right = dlname_pattern:match(leaf.vmark .. "%g+$")
   if pattern_left then
      pattern_right = dlname_pattern:sub(string.len(pattern_left)+1)
      pattern_left = pattern_left:gsub(leaf.vmark, "")
      dlname_pattern = pattern_left .. v_tag_pattern .. pattern_right
   end

   local remote_version, v_digits, download_url, download_name
   remote_version = release.tag_name:match(v_tag_pattern)
   for _, a in ipairs(release.assets) do
      if a.name:match(dlname_pattern) then
         download_name = a.name
         download_url = a.browser_download_url
         break
      end
   end

   return remote_version, download_name, download_url
end

function m.fetch (id, channel)
   local chans = { beta = 1, nightly = 1 }
   if channel and not chans[channel] then
      io.stderr:write(string.format("[%s] invalid channel: %s", id, channel))
      return false
   end
   local v_channel = channel or "release"
   local v_base_url = "https://versions.brave.com/latest"
   local v_arch = { x86_64 = "x64", aarch64 = "arm64" }
   local v_api_url = string.format(
      "%s/origin-%s-linux-%s.version",
      v_base_url, v_channel, v_arch[cpu_arch]
   )
   local f, remote_version
   f = io.popen("curl -s " .. v_api_url)
   remote_version = f:read("l")
   f:close()

   local dl_arch = { x86_64 = "amd64", aarch64 = "arm64" }
   if not dl_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end
   local dlname_base = "brave-origin"
   if channel then
      dlname_base = dlname_base .. "-" .. channel
   end
   local dlname_tpl = string.format(
      "%s-%s-linux-%s.zip",
      dlname_base, leaf.vmark, dl_arch[cpu_arch]
   )

   local dl_base_url = "https://api.github.com/repos/brave/brave-browser/releases"
   local dl_api_url = string.format("%s/tags/v%s", dl_base_url, remote_version)

   local v, n, u = m.fetch_github_release(dlname_tpl, dl_api_url)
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
   return leaf.unpack_release(id, leaf.extract_archive, "zip")
end

function m.info (id)
   io.write(string.format(
      "[%s] website: https://versions.brave.com\n", id
   ))
end

return m
