-- Action Sequence Manager for Battle Mode
-- Handles the timing and display of combat actions

local Config = require("config")

local ActionSequence = {}
ActionSequence.__index = ActionSequence

function ActionSequence.new()
    local self = setmetatable({}, ActionSequence)
    self.active = false
    self.sequence = {} -- Array of steps
    self.current_step = 1
    self.step_timer = 0
    self.on_complete = nil
    return self
end

function ActionSequence:start(sequence, on_complete)
    self.sequence = sequence
    self.current_step = 1
    self.step_timer = 0
    self.active = true
    self.on_complete = on_complete
    
    -- Start first step
    if #self.sequence > 0 then
        self:executeStep(self.sequence[1])
    end
end

function ActionSequence:executeStep(step)
    -- Execute the step's action if it has one
    if step.action then
        step.action()
    end
end

function ActionSequence:update(dt)
    if not self.active then return end
    
    self.step_timer = self.step_timer + dt
    
    local current = self.sequence[self.current_step]
    if not current then
        self:complete()
        return
    end
    
    -- Check if current step is complete
    if self.step_timer >= current.duration then
        -- Move to next step
        self.current_step = self.current_step + 1
        self.step_timer = 0
        
        if self.current_step <= #self.sequence then
            -- Execute next step
            self:executeStep(self.sequence[self.current_step])
        else
            -- Sequence complete
            self:complete()
        end
    end
end

function ActionSequence:complete()
    self.active = false
    if self.on_complete then
        self.on_complete()
    end
end

function ActionSequence:isActive()
    return self.active
end

function ActionSequence:cancel()
    self.active = false
    self.sequence = {}
    self.current_step = 1
    self.step_timer = 0
end

return ActionSequence


