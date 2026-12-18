#!/bin/lua

--------------------------------------------------------------------------------
-- helpers
--------------------------------------------------------------------------------

function dir_exists (path)
   -- appending a trailing slash works across both Unix and Windows systems
   local ok, err, code = os.rename(path .. "/", path .. "/")
   if not ok then
      if code == 13 then 
         -- code 13 means permission denied, but the directory DOES exist
         return true 
      end
      return false
   end
   return true
end

function file_exists (path)
   local f = io.open(path, "r")
   if f then
      f:close()
      return true
   else
      return false
   end
end

function mkdir_if_not_exist (path)
   if not dir_exists(path) then
      local ok = os.execute("mkdir -p " .. path)
      if not ok then
         io.stderr:write(string.format("[error] mkdir failed: %s\n", path))
         os.exit(1)
      end
   end
end

function assert_cmd (cmd)
   if not cmd then
      return false
   end
   local ok = os.execute(string.format("command -v %s &>/dev/null", cmd))
   if not ok then
      io.stderr:write(string.format("[error] command not found: %s\n", cmd))
      os.exit(1)
   end
end

function tilde_path (path)
   local str = path:gsub(home_dir, "~")
   return str
end

function str2time (date_str)
   local date_pattern = "^(%d%d%d%d)-(%d%d)-(%d%d)T(%d%d):(%d%d):(%d%d)"
   local y, mon, d, h, min, s = date_str:match(date_pattern)
   local date_obj = { year=y, month=mon, day=d, hour=h, min=min, sec=s }
   local ok, timestamp = pcall(function ()
      return os.time(date_obj)
   end)
   if not ok then
      io.stderr:write("[error] invalid date string: " .. date_str .. "\n")
      return nil
   end
   return timestamp
end

--------------------------------------------------------------------------------
-- global vars
--------------------------------------------------------------------------------

home_dir = os.getenv("HOME")
upk_seed_dir = os.getenv("UPK_SEED_DIR")
upk_data_dir = os.getenv("UPK_DATA_DIR")

self_path = debug.getinfo(1, "S").source:sub(2)
f = io.popen("realpath " .. self_path)
self_path = f:read("l")
f:close()

proj_dir = self_path:match("(.*/)"):sub(1, -2)

if upk_seed_dir and dir_exists(upk_seed_dir) then
   seed_dir = upk_seed_dir
else
   seed_dir = proj_dir .. "/seeds"
end

if upk_data_dir then
   data_dir = upk_data_dir
else
   data_dir = home_dir .. "/upk.d"
end

entry_dir = home_dir .. "/.local/share/applications"
icon_dir = home_dir .. "/.icons"
font_dir = home_dir .. "/.local/share/fonts"
app_dir = data_dir .. "/app"
app_old_dir = data_dir .. "/app.old"
app_pre_dir = data_dir .. "/app.pre"
bin_dir = data_dir .. "/bin"
db_dir  = data_dir .. "/db"
dl_dir  = data_dir .. "/dl"
run_dir = data_dir .. "/run"

function mkdirs ()
   mkdir_if_not_exist(entry_dir)
   mkdir_if_not_exist(icon_dir)
   mkdir_if_not_exist(font_dir)
   mkdir_if_not_exist(app_dir)
   mkdir_if_not_exist(app_old_dir)
   mkdir_if_not_exist(app_pre_dir)
   mkdir_if_not_exist(bin_dir)
   mkdir_if_not_exist(db_dir)
   mkdir_if_not_exist(dl_dir)
   mkdir_if_not_exist(run_dir)
end

vmark = ":XYZ:"

f = io.popen("uname -m")
cpu_arch = f:read("l")
f:close()

--------------------------------------------------------------------------------
-- modules
--------------------------------------------------------------------------------

function sandboxed_loadfile (mod_path)
   if not file_exists(mod_path) then
      io.stderr:write(string.format("[error] file not found: %s\n", mod_path))
      return false
   end
   local sandbox_env = setmetatable({}, { __index = _G })
   local func, err = loadfile(mod_path, "t", sandbox_env)
   if not func then
      io.stderr:write(string.format("[error] %s\n", err))
      return false
   else
      return func()
   end
end

-- https://github.com/rxi/json.lua
json = sandboxed_loadfile(proj_dir .. "/json.lua")
function json_decode(str)
   local ok, ret = pcall(function ()
      return json.decode(str)
   end)
   if not ok then
      return nil
   end
   return ret
end

leaf = sandboxed_loadfile(proj_dir .. "/leaf.lua")

seeds = {}

function load_seed (id)
   if seeds[id] then
      return seeds[id]
   end
   local mod_path = string.format("%s/%s/init.lua", seed_dir, id)
   seeds[id] = sandboxed_loadfile(mod_path)
   if not seeds[id] then
      return false
   end
   return seeds[id]
end

dbs = {}

db_tpl = {
   last_fetch = "",
   remote_version = "",
   local_version = "",
   download_name = "",
   download_url = "",
   extension = "",
}

function test_db (db)
   if #db_tpl ~= #db then
      return false
   end
   for k in pairs(db_tpl) do
      if not db[k] then
         return false
      end
   end
   return true
end

function load_db (id)
   if not load_seed(id) then
      return false
   end
   if dbs[id] then
      return dbs[id]
   end
   local mod_path = string.format("%s/%s.lua", db_dir, id)
   if file_exists(mod_path) then
      dbs[id] = sandboxed_loadfile(mod_path)
   end
   if not dbs[id] then
      dbs[id] = {}
      for k, v in pairs(db_tpl) do
         dbs[id][k] = v
      end
   end
   return dbs[id]
end

function save_db (id, db)
   if not load_seed(id) then
      return false
   end
   local db = db or load_db(id)
   if not test_db(db) then
      io.stderr:write(string.format("[%s] [error] invalid db\n", id))
      return false
   end
   local db_path = string.format("%s/%s.lua", db_dir, id)
   local f = io.open(db_path, "w")
   if not f then
      io.stderr:write(string.format("[%s] [error] save db failed\n", id))
      return false
   end
   f:write("m = {}\n\n")
   f:write(string.format('m.last_fetch = "%s"\n', db.last_fetch))
   f:write(string.format('m.remote_version = "%s"\n', db.remote_version))
   f:write(string.format('m.local_version = "%s"\n', db.local_version))
   f:write(string.format('m.download_name = "%s"\n', db.download_name))
   f:write(string.format('m.download_url = "%s"\n', db.download_url))
   f:write(string.format('m.extension = "%s"\n', db.extension))
   f:write("\nreturn m\n")
   f:close()
   return db
end

--------------------------------------------------------------------------------
-- main
--------------------------------------------------------------------------------

function installed_ids ()
   local cmdl = "find " .. db_dir .. " -mindepth 1 -maxdepth 1 -type f"
   cmdl = cmdl .. " -name '*.lua' -exec basename -s .lua {} \\; | sort"
   local f = io.popen(cmdl)
   local l = {}
   for id in f:lines() do
      local db = load_db(id)
      if db and string.len(db.local_version) > 0 then
         table.insert(l, id)
      end
   end
   f:close()
   return l
end

function list_installed ()
   local l = installed_ids()
   local maxlen = 0
   local strlen = 0
   for _, id in ipairs(l) do
      strlen = string.len(id)
      if maxlen < strlen then
         maxlen = strlen
      end
   end
   local column_fmt = "%-" .. maxlen .. "s"
   for _, id in ipairs(l) do
      io.write(string.format(column_fmt, id))
   end
   if #l > 0 then
      io.write("\n")
   end
end

-- function clean_dl (tag)
--    local dl_dir_tilde = tilde_path(dl_dir)
--    if os.execute(string.format("/bin/rm -rf %s/*", dl_dir)) then
--       print(string.format("==> cleaned %s/*", dl_dir_tilde))
--    end
-- end

function info (id)
   local seed = load_seed(id)
   if not seed or not seed.info then
      io.stderr:write(string.format("[%s] [error] prop not found: info\n", id))
      return false
   end
   local db = load_db(id)
   if not db then
      return false
   end
   if string.len(db.local_version) > 0 then
      io.write(string.format("[%s] local_version: %s\n", id, db.local_version))
   end
   return seed.info(id)
end

function download_file (download_url, save_path)
   local cmdl = string.format("curl -#L -o %s --url %s", save_path, download_url)
   if not os.execute(cmdl) then
      io.stderr:write(string.format("[error] downloading failed: %s\n", download_url))
      return false
   end
   return true
end

function end_dir (id)
   local seed = load_seed(id)
   if not seed or not seed.type then
      io.stderr:write(string.format("[%s] [error] prop not found: type\n", id))
      return false
   end
   local dirs = { app = app_dir, font = font_dir, icon = icon_dir }
   if not dirs[seed.type] then
      io.stderr:write(string.format("[%s] [error] invalid seed type: %s\n", id, seed.type))
      return false
   end
   return dirs[seed.type]
end

function seed_func (id, func_name, log_info)
   local seed = load_seed(id)
   if not seed then
      return false
   end
   local func = seed[func_name]
   if not func then
      io.stderr:write(string.format("[%s] [error] prop not found: %s\n", id, func_name))
      return false
   end
   io.write(log_info)
   return func(id)
end

function up_to_date (id)
   local db = load_db(id)
   if not db then
      return false
   end
   if db.local_version == db.remote_version then
      io.write(string.format("[%s] up-to-date, skipped\n", id))
      return true
   end
   return false
end

function fetch (id)
   local seed = load_seed(id)
   if not seed or not seed.fetch then
      io.stderr:write(string.format("[%s] [error] prop not found: fetch\n", id))
      return false
   end
   local db = load_db(id)
   if not db then
      return false
   end
   io.write(string.format("[%s] fetch release ...\n", id))
   if string.len(db.last_fetch) > 0 then
      local now_time = os.time()
      local last_fetch_time = str2time(db.last_fetch)
      if last_fetch_time and now_time - last_fetch_time < 7200 then
         io.write(string.format("[%s] last fetch in two hours, skipped\n", id))
         return true
      end
   end
   local ok
   ok = seed.fetch(id)
   if not ok then
      io.stderr:write(string.format("[%s] [error] fetch func failed\n", id))
      return false
   end
   db.last_fetch = os.date("%Y-%m-%dT%H:%M:%S")
   ok = save_db(id, db)
   io.write(string.format("[%s] saved db\n", id))
   return true
end

function pull (id)
   if up_to_date(id) then
      return false
   end
   return seed_func(id, "pull", string.format("[%s] pull release files ...\n", id))
end

function unpack (id)
   if up_to_date(id) then
      return false
   end
   return seed_func(id, "unpack", string.format("[%s] unpack files ...\n", id))
end

function replace (id)
   if up_to_date(id) then
      return false
   end
   local seed = load_seed(id)
   if not seed then
      return false
   end
   local end_path = end_dir(id) .. "/" .. id

   local pre_path = app_pre_dir .. "/" .. id
   if not dir_exists(pre_path) then
      -- io.stderr:write(string.format("[%s] [error] pre unpacked not found\n", id))
      return true
   end

   local old_path = app_old_dir .. "/" .. id
   local ok
   if dir_exists(end_path) then
      if dir_exists(old_path) then
         ok = os.execute("/bin/rm -rf " .. old_path)
         if not ok then
            io.stderr:write(string.format("[%s] [error] remove old backup failed\n", id))
            return false
         end
      end
      ok = os.execute(string.format("mv %s %s", end_path, old_path))
      if not ok then
         io.stderr:write(string.format("[%s] [error] backup current failed\n", id))
         return false
      end
      io.write(string.format("[%s] backup current to app.old\n", id))
   end

   ok = os.execute(string.format("mv %s %s", pre_path, end_path))
   if not ok then
      io.stderr:write(string.format("[%s] [error] replace new release failed\n", id))
      return false
   end

   if seed.type == "font" then
      os.execute("fc-cache -f")
   end

   local db = load_db(id)
   if not db then
      return false
   end
   db.local_version = db.remote_version
   save_db(id, db)

   io.write(string.format("[%s] replace new release done\n", id))
   return true
end

function offload (id)
   local seed = load_seed(id)
   if not seed then
      return false
   end
   local end_path = end_dir(id) .. "/" .. id
   local ok = os.execute("/bin/rm -rf " .. end_path)
   if not ok then
      io.stderr:write(string.format("[%s] [error] offload failed: %s\n", id, tilde_path(end_path)))
      return false
   end
   local db = load_db(id)
   if not db then
      return false
   end
   db.local_version = ""
   save_db(id, db)

   io.write(string.format("[%s] removed '%s'\n", id, tilde_path(end_path)))
   return true
end

function test_resource (id, r, how)
   local howto = { link = 1, unlink = 1 }
   if not howto[how] then
      io.stderr:write(string.format("[%s] [error] invalid resource action: how\n", id))
      return false
   end
   local seed_path = seed_dir .. "/" .. id
   local end_path = end_dir(id) .. "/" .. id
   local basefile_group = { icon = 1, copy = 1, copylink = 1, entry = 1 }
   if basefile_group[r.type] then
      if not r.basename then
         io.stderr:write(string.format("[%s] [error] invalid resource: %s.basename\n", id, r.type))
         return false
      end
      local basename_fp = seed_path .. "/" .. r.basename
      if not file_exists(basename_fp) then
         io.stderr:write(string.format("[error] file not found: %s\n", basename_fp))
         return false
      end
   end
   local exec_group = { link = 1, entry = 1 }
   if how == "link" and exec_group[r.type] then
      if not r.exec then
         io.stderr:write(string.format("[%s] [error] invalid resource: %s.exec\n", id, r.type))
         return false
      end
      local exec_fp = end_path .. "/" .. r.exec
      if not file_exists(exec_fp) then
         io.stderr:write(string.format("[error] file not found: %s\n", exec_fp))
         return false
      end
   end
   if not r.basename and r.type == "link" then
      if r.exec:match("/") then
         r.basename = r.exec:match("/[^/]+$"):sub(2)
      else
         r.basename = r.exec
      end
   end
   if r.type == "copylink" then
      r.exec = r.basename
   end
   return true
end

function put_resource (id, r, how, dst_dir)
   if not test_resource(id, r, how) then
      return false
   end
   local seed_path = seed_dir .. "/" .. id
   local src_path = seed_path .. "/" .. r.basename
   local dst_path = dst_dir .. "/" .. r.basename
   local cmdl = {
      link = string.format("cp -f %s %s", src_path, dst_path),
      unlink = string.format("rm -f %s", dst_path),
   }
   local verb = { link = "copy", unlink = "remove" }
   local verb_past = { link = "copied", unlink = "removed" }
   local ok = os.execute(cmdl[how])
   if not ok then
      io.stderr:write(string.format("[%s] [error] %s failed: %s\n", id, verb[how], r.basename))
      return false
   end
   io.write(string.format("[%s] %s '%s'\n", id, verb_past[how], tilde_path(dst_path)))
   return true
end

function ln_resource (id, r, how)
   if not test_resource(id, r, how) then
      return false
   end
   local exec_path = "../app/" .. id .. "/" .. r.exec
   local link_path = bin_dir .. "/" .. r.basename
   local cmdl = {
      link = string.format("ln -sf %s %s", exec_path, link_path),
      unlink = string.format("rm -f %s", link_path),
   }
   local verb = { link = "link", unlink = "unlink" }
   local verb_past = { link = "linked", unlink = "removed" }
   local ok = os.execute(cmdl[how])
   if not ok then
      io.stderr:write(string.format("[%s] [error] %s failed: %s\n", id, verb[how], r.exec))
      return false
   end
   io.write(string.format("[%s] %s '%s'\n", id, verb_past[how], tilde_path(link_path)))
   return true
end

function ln_entry (id, r, how)
   if not test_resource(id, r, how) then
      return false
   end
   local end_path = end_dir(id) .. "/" .. id
   local seed_path = seed_dir .. "/" .. id
   local src_path = seed_path .. "/" .. r.basename
   local dst_path = entry_dir .. "/" .. r.basename
   local exec_path = end_path .. "/" .. r.exec
   local cmdl = {
      link = string.format("update-desktop-database %s", entry_dir),
      unlink = string.format("rm -f %s", dst_path),
   }
   local verb = { link = "create", unlink = "remove" }
   local verb_past = { link = "created", unlink = "removed" }
   if how == "link" then
      local f, t
      f = io.open(src_path, "r")
      t = f:read("a")
      f:close()
      t = t:gsub("Exec=", "Exec=" .. exec_path)
      f = io.open(dst_path, "w")
      f:write(t)
      f:close()
   end
   local ok = os.execute(cmdl[how])
   if not ok then
      io.stderr:write(string.format("[%s] [error] %s failed: %s\n", id, verb[how], r.basename))
      return false
   end
   io.write(string.format("[%s] %s '%s'\n", id, verb_past[how], tilde_path(dst_path)))
   return true
end

function link_resources (id, how)
   local seed = load_seed(id)
   if not seed then
      return false
   end
   local end_path = end_dir(id) .. "/" .. id
   if how == "link" then
      mkdir_if_not_exist(end_path)
   end
   local seed_path = seed_dir .. "/" .. id
   if not seed.resources then
      io.stderr:write(string.format("[%s] [error] prop not found: resources\n", id))
      return false
   end
   for _, r in ipairs(seed.resources) do
      if r.type == "icon" then
         put_resource(id, r, how, icon_dir)
      elseif r.type == "copy" then
         put_resource(id, r, how, end_path)
      elseif r.type == "link" then
         ln_resource(id, r, how)
      elseif r.type == "copylink" then
         if put_resource(id, r, how, end_path) and ln_resource(id, r, how) then end
      elseif r.type == "entry" then
         ln_entry(id, r, how)
      end
   end
   return true
end

function link (id)
   link_resources(id, "link")
end

function unlink (id)
   link_resources(id, "unlink")
end

function install (id)
   if fetch(id) and pull(id) and unpack(id) and replace(id) and link(id) then end
end

function update (id)
   install(id)
end

function remove (id)
   if unlink(id) and offload(id) then end
end

function germinate_seed (id, act)
   _ENV[act](id)
end

--------------------------------------------------------------------------------
-- args
--------------------------------------------------------------------------------

help_info = [=[
usage: upk.lua <act> [options]
acts:
 list                              list installed packages
 install|update|remove [pkg_ids]   no pkg_ids means all installed
 link|unlink           [pkg_ids]   enable desktop or cli entries
 clean                 <dl|old>    clean downloads or backups
 -h|--help
]=]

act = arg[1]

cmds = {
   fetch = 1, pull = 1,
   unpack = 1, replace = 1, offload = 1,
   link = 1, unlink = 1,
   install = 1, update = 1, remove = 1,
   ls = 1, list = 1, clean = 1, info = 1,
   ["-h"] = 1, ["--help"] = 1,
}

if not cmds[act] then
   io.write(help_info)
   os.exit(1)
else
   mkdirs()
end

if act == "-h" or act == "--help" then
   io.write(help_info)
   os.exit(0)
elseif act == "ls" or act == "list" then
   list_installed()
elseif act == "clean" then
   -- clean_dl(arg[2])
elseif act == "info" then
   info(arg[2])
else
   ids = { table.unpack(arg, 2) }
   if #ids == 0 then
      ids = installed_ids()
      if #ids == 0 then
         io.write("[info] no package installed\n")
         os.exit(0)
      end
   end
   if #ids == 0 then
      io.stderr:write("[error] missing ids\n")
      os.exit(1)
   end
   for _, id in ipairs(ids) do
      germinate_seed(id, act)
   end
end
