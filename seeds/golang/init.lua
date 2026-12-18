m = {}

m.type = "app"

m.resources = {
   { type = "link", exec = "bin/go" },
}

function m.fetch (id)
   assert_cmd("curl")
   local api_url = "https://go.dev/dl/?mode=json"
   local f, api_ret
   f = io.popen("curl -s " .. api_url)
   api_ret = f:read("a")
   f:close()
   obj = json_decode(api_ret)
   if not obj then
      io.stderr:write(string.format(
         "[%s] [error] invalid api return: %s", id, api_url
      ))
      return false
   end
   if not obj[1] or not obj[1].version then
      return false
   end
   remote_version = obj[1].version:sub(3)

   local dl_arch = { x86_64 = "amd64", aarch64 = "arm64" }
   if not dl_arch[cpu_arch] then
      io.stderr:write(string.format(
         "[%s] cpu arch not supported: %s\n", id, cpu_arch
      ))
      return false
   end

   local cap, download_name, download_url
   local dl_pattern = "^[%w%.]+linux%-" .. dl_arch[cpu_arch] .. "[%a%.]+$"
   for _, f in ipairs(obj[1].files) do
      cap = f.filename:match(dl_pattern)
      if cap then
         download_name = cap
         download_url = "https://go.dev/dl/" .. download_name
         break
      end
   end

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
   return leaf.unpack_release(id, leaf.extract_archive, "tarball")
end

function m.info (id)
   io.write(string.format(
      "[%s] repo: https://go.dev\n", id
   ))
end

return m
