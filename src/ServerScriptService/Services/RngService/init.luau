local RngService = {}
RngService.RNGs = {
    Default = require(script.Default)
}

local function GetRNG(Type :string?)
	Type = Type or "Default"
	if RngService.RNGs[Type] then
		return RngService.RNGs[Type]
	end
	local RngModule = script:FindFirstChild(Type)
	if not RngModule then
		warn("RngModule not found: " , Type)
		return
	end
	local RNG = require(RngModule)
	RngService.RNGs[Type] = RNG
	return RNG
end

function RngService.rollWeighted(array: { [string]: number }, Type: string? | () -> Random?)
    local RNG = (if Type and typeof(Type) == "function" then Type() else GetRNG(Type))()
    if not RNG then return end
    
    local total = 0
    for _, weight in pairs(array) do
        total += weight
    end
    
    if total <= 0 then return end
    
    local roll = RNG:NextNumber() * total

    for key, weight in pairs(array) do
        roll -= weight
        if roll <= 0 then
            return key
        end
    end
    
    return
end

return RngService
