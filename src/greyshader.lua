-- Draws dead land as cold grey and healed land in full colour.
-- Land uses the healing map with a dithered pixel edge; the backdrop fades as one.
return function()
    return love.graphics.newShader([[
        extern Image mask;
        extern vec2 maskSize;   // healing map size in game pixels
        extern vec2 maskOrigin; // its top-left corner
        extern vec2 camera;
        extern vec2 view;
        extern number ambient;  // 0 or more: use this everywhere instead of the map

        extern vec3 tint;       // the light of the hour, on living colour only

        number bayer(vec2 p) {
            vec2 a = mod(floor(p), 2.0);
            vec2 b = mod(floor(p / 2.0), 2.0);
            number lo = mod(2.0 * a.x + 3.0 * a.y, 4.0);
            number hi = mod(2.0 * b.x + 3.0 * b.y, 4.0);
            return (4.0 * lo + hi + 0.5) / 16.0;
        }

        vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) {
            vec4 p = Texel(tex, uv);
            vec3 lit = p.rgb * tint;
            number lum = dot(p.rgb, vec3(0.30, 0.59, 0.11));
            vec3 grey = mix(vec3(0.15, 0.16, 0.23), vec3(0.74, 0.77, 0.82), lum) * p.a * mix(vec3(1.0), tint, 0.45);
            if (ambient >= 0.0) return vec4(mix(grey, lit, ambient), p.a);

            vec2 world = floor(uv * view) + camera;
            number h = Texel(mask, (world + 0.5 - maskOrigin) / maskSize).r;
            number edge = bayer(world);
            // grey -> half-woken -> full colour, each step dithered
            number level = 0.5 * step(edge, h * 2.4 - 0.15) + 0.5 * step(edge, h * 2.4 - 1.1);
            return vec4(mix(grey, lit, level), p.a);
        }
    ]])
end
