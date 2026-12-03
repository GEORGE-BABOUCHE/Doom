local UniversalHelper = {}

function UniversalHelper:round(n: number, floatingPoint: number?): number
    floatingPoint = floatingPoint or 2
    local formatted = string.format(`%.{floatingPoint}f`, n)
    return tonumber(formatted) or n
end

function UniversalHelper:roundVector3(vector: Vector3, floatingPoint: number?): Vector3
    return Vector3.new(
        self:round(vector.X, floatingPoint),
        self:round(vector.Y, floatingPoint),
        self:round(vector.Z, floatingPoint)
    )
end

function UniversalHelper:AbsVector3(vector: Vector3): Vector3
    return Vector3.new(
        math.abs(vector.X),
        math.abs(vector.Y),
        math.abs(vector.Z)
    )
end

return UniversalHelper