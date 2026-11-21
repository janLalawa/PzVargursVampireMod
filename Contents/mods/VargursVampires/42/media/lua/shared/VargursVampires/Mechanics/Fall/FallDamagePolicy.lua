local FallDamagePolicy = {
    brakeWindow = 0.35,
    curve = {
        { drop = 0.00, landingDrop = 0.00 },
        { drop = 1.00, landingDrop = 0.45 },
        { drop = 2.00, landingDrop = 1.00 },
        { drop = 3.00, landingDrop = 1.30 },
        { drop = 4.00, landingDrop = 2.20 },
        { drop = 5.00, landingDrop = 3.49 },
        { drop = 5.50, landingDrop = 5.50 },
    },
}

return FallDamagePolicy