m = {}

m.type = "app"

m.resources = {
   { type = "icon", basename = "brave-origin-nightly.svg" },
   { type = "entry", basename = "brave-origin-nightly.desktop", exec = "brave-origin-nightly" },
}

function m.fetch (id)
   local seed = load_seed("brave-origin")
   return seed.fetch(id, "nightly")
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
