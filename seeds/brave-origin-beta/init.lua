m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "brave-origin-beta.svg" },
   { type = "entry", basename = "brave-origin-beta.desktop", exec = "brave-origin-beta" },
}

function m.fetch (id)
   local seed = load_seed("brave-origin")
   return seed.fetch(id, "beta")
end

function m.pull (id)
   local seed = load_seed("brave-origin")
   return seed.pull(id)
end

function m.unpack (id)
   local seed = load_seed("brave-origin")
   return seed.unpack(id)
end

return m
