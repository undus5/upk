m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "waterfox.svg" },
   { type = "entry", basename = "waterfox.desktop", exec = "waterfox" },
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

   local github_repo = "BrowserWorks/waterfox"
   local remote_version = leaf.fetch_github_release(github_repo)

   local download_name, download_url
   download_name = string.format(
      "waterfox-%s.tar.bz2",
      remote_version
   )
   download_url = "https://cdn.waterfox.com/waterfox/releases/%s/Linux_%s/%s"
   download_url = string.format(
      download_url, remote_version, dl_arch[cpu_arch], download_name
   )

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
      "[%s] website: https://www.waterfox.com\n", id
   ))
end

return m
