-- Trainer note: which Druid spells (or new ranks) you can train at a level,
-- from the research's learn levels. Rank 1 of a spell learned from a class
-- quest, a book or a talent is left out (the trainer only teaches its later
-- ranks); so are forms that come from quests or talents.
local _, ns = ...

local Training = {}
ns.Training = Training

-- New spells and ranks at exactly this level: { { name, rank } ... }.
function Training.At(level)
    local out = {}
    for _, s in ipairs(ns.Data.Spells or {}) do
        if s.trainer ~= false then
            if s.ranks and #s.ranks > 0 then
                for _, r in ipairs(s.ranks) do
                    if r.level == level and (r.rank or 1) >= (s.trainer_from_rank or 1) then table.insert(out, { name = s.name, rank = r.rank }) end
                end
            elseif s.level == level and not s.trainer_from_rank then
                table.insert(out, { name = s.name })
            end
        end
    end
    for _, f in ipairs(ns.Data.Forms or {}) do
        if f.how == "trainer" and f.level == level then table.insert(out, { name = f.name }) end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

function Training.Names(list)
    local t = {}
    for _, e in ipairs(list) do
        table.insert(t, e.rank and e.rank > 1 and (e.name .. " (rank " .. e.rank .. ")") or e.name)
    end
    return table.concat(t, ", ")
end

-- The level-up note (chat line and toast). Returns the list (tests read it).
function Training.OnLevelUp(level)
    local list = Training.At(level)
    if #list > 0 and ns.isDruid then
        local text = Training.Names(list)
        ns.Print(("Level %d: new at your Druid trainer: %s."):format(level, text))
        ns.Toast.Show("New at your trainer", text, ns.Progress.Icon(list[1].name))
    end
    return list
end
