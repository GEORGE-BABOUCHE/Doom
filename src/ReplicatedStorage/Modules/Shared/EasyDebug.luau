local EasyDebug = {}
EasyDebug.__index = EasyDebug

EasyDebug._storage = {}

function EasyDebug.time(fn: ()-> any,id :string,...) 
    local self = setmetatable({}, EasyDebug)
    self.id = id
    local start = os.clock()
    local results = table.pack(fn(...))
    self.elapsed = (os.clock() - start)
    return self, table.unpack(results, 1, results.n)
end

function EasyDebug:Annouce(pre: any,post :any)
    warn(pre,string.format("%.3f ms",self.elapsed*1000),post or "")
    return self
end

function EasyDebug:Write()
   EasyDebug._storage[self.id] = {self = self,data = {}}
   return self
end

function EasyDebug:Save()
    if not EasyDebug._storage[self.id] then self:Write() end
   table.insert(EasyDebug._storage[self.id].data,self.elapsed)
   return self
end

function EasyDebug:Average(announce :boolean?)
    local avg = 0
    local min = math.huge
    local max = 0
    for _,v in pairs(EasyDebug._storage[self.id].data) do
        v *= 1000
        avg += v
        min = math.min(min,v)
        max = math.max(max,v)
    end
    avg /= #EasyDebug._storage[self.id].data
    if announce then
        warn(string.format("Processus: %s | Average: %.3f ms | Min: %.3f ms | Max: %.3f ms",self.id,avg,min,max))
    end
    self.average = avg
    return self
end

return EasyDebug