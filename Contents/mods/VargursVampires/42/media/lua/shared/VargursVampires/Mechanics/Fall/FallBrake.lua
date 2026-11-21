local FallDamagePolicy = require("VargursVampires/Mechanics/Fall/FallDamagePolicy")

local FallBrake = {}

local GRAVITY = 5.0010414

function FallBrake.evaluate(speed, remaining)
    local effectiveDrop = speed * speed / (2 * GRAVITY) + remaining
    local curve = FallDamagePolicy.curve
    for index = 2, #curve do
        local upper = curve[index]
        if effectiveDrop < upper.drop then
            if remaining > FallDamagePolicy.brakeWindow then return nil, false end

            local lower = curve[index - 1]
            local fraction = (effectiveDrop - lower.drop) / (upper.drop - lower.drop)
            local landingDrop = lower.landingDrop + fraction * (upper.landingDrop - lower.landingDrop)
            if landingDrop <= remaining or landingDrop >= effectiveDrop then return nil, false end

            return math.sqrt(2 * GRAVITY * (landingDrop - remaining)), false
        end
    end
    return nil, true
end

return FallBrake