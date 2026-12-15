local count = 0
function Show()
	local handle = io.popen("cd zig && zig build check --color on 2>&1")
	if handle == nil then
		print("Handle nilthew")
		return
	end
	local output = handle:read("*a")
	handle:close()
	os.execute("clear;");

	while true do
		local startPos, endPosOrig = output:find("to see all references", 1, true)
		if startPos == nil or endPosOrig == nil then
			break
		end

		local _, endPos = output:find("--listen=-", 1, endPosOrig)
		if _ == nil or endPos == nil then
			goto continue
		end
		local result = {
			output:sub(1, startPos - 1),
			output:sub(endPos + 1)
		}
		output = table.concat(result);
		::continue::
	end
	print(output)
end

while true do
	if count >= 6 then
		count = 0
		Show()
	end
	count = count + 1;
	os.execute("sleep 1");
end
