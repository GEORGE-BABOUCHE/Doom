return function ()
	local Time = os.time()
	local osclock = os.clock()/Time
	local Guid = game:GetService("HttpService"):GenerateGUID(false)
	local Number = math.floor((os.clock()//math.random())*-Time)
	local combined = tostring(Time)..tostring(osclock)..Guid..tostring(Number)

	local hash = 2166136261
	for i = 1, #combined do
		hash = bit32.bxor(hash, combined:byte(i))
		hash = bit32.band(hash * 16777619, 0xFFFFFFFF)
	end

	return Random.new(hash)
end
