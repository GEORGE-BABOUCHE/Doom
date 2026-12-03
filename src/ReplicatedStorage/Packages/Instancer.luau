export type Child = {
	type: string,
	properties: { [string]: any }?,
	children: { Child }?,
}

export type BetterInstance = {
	properties: { [string]: any }?,
	children: { Child }?,
}

local function createInstance(type: string, properties: { [string]: any }?)
	local success, result = pcall(Instance.new, type)
	if not success then
		error("Failed to create instance of type " .. type .. ": " .. result)
	end
	if properties then
		for property, value in pairs(properties) do
			result[property] = value
		end
	end
	return result
end

local function createInstanceHierarchy(parent: Instance, child: Child)
    print(child.properties)
	local instance = createInstance(child.type, child.properties)
	instance.Parent = parent
	if child.children then
		for _, child in ipairs(child.children) do
			createInstanceHierarchy(instance, child)
		end
	end
end

local Instancer = {}

function Instancer.new(type: string)
    return function(instance: BetterInstance)
    	local root = createInstance(type, instance.properties)
    	if instance.children then
         
    		for i, child in pairs(instance.children) do
    			createInstanceHierarchy(root, child)
    		end
    	end
    	return root
    end
end

return Instancer
