-- Ugyanaz a feladat Luaban: metodushivas metatablan at, kozvetlen fuggvenyhivas, objektumfoglalas.
local clock = os.clock
local function best(name, units, reps, f)
  local t, r = math.huge, nil
  for _ = 1, reps do collectgarbage(); local a = clock(); r = f(); local d = clock() - a; if d < t then t = d end end
  print(string.format("lua\t%s\t%.2f\t%s", name, t / units * 1e9, tostring(r)))
end
local Square, Rect, Circle = {}, {}, {}
Square.__index = Square; Rect.__index = Rect; Circle.__index = Circle
function Square:area() local a = self.a; return a * a end
function Rect:area() return self.a * self.b end
function Circle:area() local r = self.r; return 3.0 * r * r end
local count, rounds = 1000, 3000
local objs, squares, seed = {}, {}, 42
for k = 0, count - 1 do
  seed = (seed * 1103515245 + 12345) & 0xffffffff
  local t, x, y = (seed >> 16) % 3, k % 10 + 1.0, k % 7 + 1.0
  objs[k + 1] = t == 0 and setmetatable({ a = x }, Square) or t == 1 and setmetatable({ a = x, b = y }, Rect) or setmetatable({ r = x }, Circle)
  squares[k + 1] = x
end
local function sum(n, xs) local t = 0.0; for _ = 1, n do for i = 1, #xs do t = t + xs[i]:area() end end; return t end
local function sq(a) return a * a end
local function sumDirect(n, xs) local t = 0.0; for _ = 1, n do for i = 1, #xs do t = t + sq(xs[i]) end end; return t end
best("generic", count * rounds, 9, function() return sumDirect(rounds, squares) end)
best("class", count * rounds, 9, function() return sum(rounds, objs) end)
local depth, trees = 15, 20
local function make(d) if d == 0 then return {} end; return { l = make(d - 1), r = make(d - 1) } end
local function check(n) local l, r = n.l, n.r; if not l or not r then return 1 end; return 1 + check(l) + check(r) end
best("trees", ((1 << (depth + 1)) - 1) * trees, 5, function() local t = 0; for _ = 1, trees do t = t + check(make(depth)) end; return t + 0.0 end)
