-- Messages are only checked for spam when long enough to judge, otherwise
-- short ones like "OK" or "see you there" get flagged
local MIN_LETTERS = 10
local MIN_WORDS = 10

-- share of the (ASCII) letters that are uppercase
local function caps_ratio(str)
	local _, letters = str:gsub("%a", "")
	local _, caps = str:gsub("%u", "")
	if letters < MIN_LETTERS then
		return 0
	end
	return caps / letters
end

-- true if one word makes up at least `ratio` of all words
local function words_ratio(str, ratio)
	local counts, total = {}, 0
	for w in str:gmatch("%S+") do
		if not w:match("^%p+$") then -- skip quote markers and the like
			w = w:lower()
			counts[w] = (counts[w] or 0) + 1
			total = total + 1
		end
	end
	if total < MIN_WORDS then
		return false
	end
	for _, n in pairs(counts) do
		if n / total >= ratio then
			return true
		end
	end
	return false
end

function mail.check_spam(message)
	-- ignore quoted lines of a reply or forward
	local body = ("\n" .. (message.body or "")):gsub("\n>[^\n]*", "")
	local subject = message.subject or ""
	local spam_checks = {}
	if caps_ratio(subject) == 1 or caps_ratio(body) > 0.4 then
		table.insert(spam_checks, "caps")
	end
	if words_ratio(subject, 0.6) or words_ratio(body, 0.2) then
		table.insert(spam_checks, "words")
	end
	return spam_checks
end
