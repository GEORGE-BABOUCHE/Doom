local Mesh = {}
local AXES = { "X", "Y", "Z" }

-- Merges two boxes when they share a face (equal on the other two axes, touching on one).
function Mesh.tryMergeBlocks(a, b, tolOverride: number?)
	local tol = tolOverride or 0.001
	local aMin, aMax, bMin, bMax = a.center - a.size * 0.5, a.center + a.size * 0.5, b.center - b.size * 0.5, b.center + b.size * 0.5
	for _, ax in AXES do
		local same = true
		for _, o in AXES do
			if o ~= ax and (math.abs(aMin[o] - bMin[o]) >= tol or math.abs(aMax[o] - bMax[o]) >= tol) then same = false break end
		end
		if same and (math.abs(aMax[ax] - bMin[ax]) < tol or math.abs(bMax[ax] - aMin[ax]) < tol) then
			local mn = Vector3.new(aMin.X, aMin.Y, aMin.Z)
			local mx = Vector3.new(aMax.X, aMax.Y, aMax.Z)
			local lo, hi = math.min(aMin[ax], bMin[ax]), math.max(aMax[ax], bMax[ax])
			mn = if ax == "X" then Vector3.new(lo, mn.Y, mn.Z) elseif ax == "Y" then Vector3.new(mn.X, lo, mn.Z) else Vector3.new(mn.X, mn.Y, lo)
			mx = if ax == "X" then Vector3.new(hi, mx.Y, mx.Z) elseif ax == "Y" then Vector3.new(mx.X, hi, mx.Z) else Vector3.new(mx.X, mx.Y, hi)
			return { center = (mn + mx) * 0.5, size = mx - mn }
		end
	end
	return nil
end

-- Repeatedly merges neighbours until nothing merges.
function Mesh.greedyMergeBlocks(blocks)
	local merged, changed = blocks, true
	while changed do
		changed = false
		local out, used = {}, {}
		for i = 1, #merged do
			if used[i] then continue end
			local current = merged[i]
			local tol = if (current.size.X + current.size.Y + current.size.Z) / 3 < 2 then 0.01 else nil
			for j = i + 1, #merged do
				if used[j] then continue end
				local m = Mesh.tryMergeBlocks(current, merged[j], tol)
				if m then current, used[j], changed = m, true, true end
			end
			table.insert(out, current)
		end
		merged = out
	end
	return merged
end

return Mesh
