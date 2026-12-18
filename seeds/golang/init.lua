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

   local f_arch = { x86_64 = "amd64", aarch64 = "arm64" }

   -- for _, f in ipairs(obj[1].files) do
   --    local match
   --    match = f.filename:match("^[%w%.]+linux%-amd64[%a%.]+$")
   --    if match then
   --       filename = match
   --       download_url = "https://go.dev/dl/" .. filename
   --       break
   --    end
   -- end


   -- local dl_arch = { x86_64 = "amd64", aarch64 = "arm64" }
   -- local dlname_tpl = string.format(
   --    "caddy_%s_linux_%s.tar.gz",
   --    vmark, dl_arch[cpu_arch]
   -- )
   -- local db = load_db(id)
   -- db.remote_version = rver
   -- db.download_name = dlname
   -- db.download_url = dlurl
   -- return save_db(id, db)
end

function m.pull (id)
   return leaf.pull_release(id)
end

function m.unpack (id)
   return leaf.unpack_release(id, leaf.extract_archive, "tarball")
end

function m.info (id)
   io.write("[golang] repo: https://go.dev\n")
end

return m
