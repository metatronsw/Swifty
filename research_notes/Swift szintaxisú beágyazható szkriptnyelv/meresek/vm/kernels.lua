-- Ugyanaz a negy feladat Luaban, idiomatikus helyi fuggvenyekkel.
local clock = os.clock

local function best(name, reps, f)
  local t = math.huge
  local r
  for _ = 1, reps do
    local a = clock()
    r = f()
    local d = clock() - a
    if d < t then t = d end
  end
  print(string.format("lua\t%s\t%.4f\t%s", name, t, tostring(r)))
end

local function fib(n)
  if n < 2 then return n end
  return fib(n - 1) + fib(n - 2)
end

local function loop(n)
  local s = 0
  for i = 0, n - 1 do
    if i % 3 == 0 then s = s + i else s = s - 1 end
  end
  return s
end

local function sieve(n)
  local flags = {}
  for i = 1, n + 1 do flags[i] = true end
  local count = 0
  local t = clock()
  local i = 2
  while i <= n do
    if flags[i + 1] then
      count = count + 1
      local j = i * i
      while j <= n do
        flags[j + 1] = false
        j = j + i
      end
    end
    i = i + 1
  end
  return count, clock() - t
end

local function particles(steps)
  local ps = {}
  for i = 0, 999 do
    ps[i + 1] = { x = (i % 100) + 0.0, y = (i % 50) + 0.0, vx = (i % 7) - 3.0, vy = (i % 5) - 2.0 }
  end
  local dt = 0.01
  local t = clock()
  for _ = 1, steps do
    for i = 1, #ps do
      local p = ps[i]
      p.x = p.x + p.vx * dt
      p.y = p.y + p.vy * dt
      if p.x < 0.0 or p.x > 100.0 then p.vx = -p.vx end
      if p.y < 0.0 or p.y > 100.0 then p.vy = -p.vy end
    end
  end
  t = clock() - t
  local sum = 0.0
  for i = 1, #ps do sum = sum + ps[i].x + ps[i].y end
  return sum, t
end

-- Szotarmuveletek: szavak szamlalasa.
local function words(n)
  local w = {}
  for i = 0, 999 do w[i + 1] = "word" .. i end
  local counts = {}
  local t = clock()
  for i = 0, n - 1 do
    local k = w[i % 1000 + 1]
    counts[k] = (counts[k] or 0) + 1
  end
  t = clock() - t
  return counts["word7"], t
end

best("fib", 9, function() return fib(32) end)
best("loop", 9, function() return loop(20000000) end)

local function inner(name, reps, f)
  local t, r = math.huge, nil
  for _ = 1, reps do
    local v, d = f()
    r = v
    if d < t then t = d end
  end
  print(string.format("lua\t%s\t%.4f\t%s", name, t, tostring(r)))
end
inner("sieve", 9, function() return sieve(2000000) end)
inner("particles", 9, function() return particles(2000) end)
inner("words", 5, function() return words(5000000) end)
