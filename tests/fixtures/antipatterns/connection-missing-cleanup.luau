local connection = Signal.Event:Connect(function()
	self:Refresh()
end)

function Controller:Destroy()
	self.label:Destroy()
end
