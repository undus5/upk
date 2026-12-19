m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "tor-browser.svg" },
   { type = "entry", basename = "tor-browser.desktop", exec = "Browser/start-tor-browser" },
}

function m.fetch (id)
   local db = load_db(id)
   if string.len(db.remote_version) > 0 then
      return true
   end

   local dl_arch = { x86_64 = "x86_64", aarch64 = "aarch64" }
   if not dl_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end

   local base_url = "https://dist.torproject.org/torbrowser"
   local pattern_v = "[0-9]+\\.[0-9]+\\.[0-9]+"
   local pattern_h = string.format('href="%s', pattern_v)
   local cmdl
   cmdl = "curl -s %s | grep -Eo '%s' | grep -Eo '%s'"
   cmdl = string.format(cmdl, base_url .. "/", pattern_h, pattern_v)

   local f, remote_version
   f = io.popen(cmdl)
   remote_version = f:read("l")
   f:close()

   local download_name, download_url
   download_name = string.format(
      "tor-browser-linux-%s-%s.tar.xz",
      dl_arch[cpu_arch], remote_version
   )
   download_url = base_url .. "/%s/%s"
   download_url = string.format(download_url, remote_version, download_name)

   db.remote_version = "0"
   db.download_name = download_name
   db.download_url = download_url
   return save_db(id, db)
end

function m.pull (id)
   return leaf.pull_release(id)
end

function m.unpack (id)
   return leaf.unpack_release(id, leaf.extract_archive, "tarball")
end

function m.info (id)
   io.write(string.format(
      "[%s] website: https://www.torproject.org\n", id
   ))
end

return m
