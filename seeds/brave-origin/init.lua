m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "brave-origin.svg" },
   { type = "entry", basename = "brave-origin.desktop", exec = "brave-origin" },
}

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

   local github_repo = "brave/brave-browser"
   local dl_base_url = "https://api.github.com/repos/brave/brave-browser/releases"
   local dl_api_url = string.format("%s/tags/v%s", dl_base_url, remote_version)

   local v, n, u = leaf.fetch_github_release(
      github_repo, dlname_tpl, { api_url = dl_api_url }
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
   return leaf.unpack_release(id, leaf.extract_archive, "zip")
end

function m.info (id)
   io.write(string.format(
      "[%s] website: https://versions.brave.com\n", id
   ))
end

return m
