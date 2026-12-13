local imgui = require("mimgui.new")

local M = {}
local notifications = {}
M.__version = 1
-- Налаштування карток
local CARD_WIDTH = 320
local HEADER_HEIGHT = 30
local PROGRESS_HEIGHT = 4
local CARD_ROUNDING = 8
local CARD_SPACING = 10
local SCREEN_MARGIN = 20
local MAX_TEXT_LINES = 3

-- Кольори
local BODY_COLOR = imgui.ImVec4(0.10, 0.10, 0.10, 0.97)
local TEXT_COLOR = imgui.ImVec4(0.92, 0.92, 0.92, 1.0)
local PROGRESS_BG = imgui.ImVec4(0.25, 0.25, 0.25, 1.0)

-- Перенесення тексту
local function wrapText(text, maxWidth)
    local lines = {}

    for paragraph in (text .. "\n"):gmatch("(.-)\n") do
        local current = ""

        if paragraph == "" then
            table.insert(lines, "")
        else
            for word in paragraph:gmatch("%S+") do
                local candidate = current == "" and word or current .. " " .. word

                if current ~= "" and imgui.CalcTextSize(candidate).x > maxWidth then
                    table.insert(lines, current)
                    current = word
                else
                    current = candidate
                end
            end

            if current ~= "" then
                table.insert(lines, current)
            end
        end
    end

    if #lines == 0 then
        lines[1] = ""
    end

    -- Обмеження кількості рядків
    if #lines > MAX_TEXT_LINES then
        for i = MAX_TEXT_LINES + 1, #lines do
            lines[i] = nil
        end

        lines[MAX_TEXT_LINES] = lines[MAX_TEXT_LINES] .. "..."
    end

    return lines
end

-- Додавання сповіщення
function M.add(title, message, headerColor, lifetime)
    lifetime = tonumber(lifetime) or 5

    if lifetime <= 0 then
        lifetime = 0.1
    end

    table.insert(notifications, {
        title = tostring(title or "Сповіщення"),
        message = tostring(message or ""),
        color = headerColor or imgui.ImVec4(0.20, 0.45, 0.75, 1.0),

        lifetime = lifetime,
        remaining = lifetime
    })

end

-- Відображення сповіщень
function M.render()
    if #notifications == 0 then
        return
    end

    local dt = imgui.GetIO().DeltaTime

    -- Оновлення таймерів та видалення завершених сповіщень
    for i = #notifications, 1, -1 do
        local notification = notifications[i]

        notification.remaining = notification.remaining - dt

        if notification.remaining <= 0 then
            table.remove(notifications, i)
        end
    end

    if #notifications == 0 then
        return
    end

    local screenWidth, screenHeight = getScreenResolution()
    local draw = imgui.GetForegroundDrawList()

    local x = screenWidth - CARD_WIDTH - SCREEN_MARGIN
    local y = SCREEN_MARGIN

    local lineHeight = imgui.CalcTextSize("Ag").y

    for _, notification in ipairs(notifications) do

        local lines = wrapText(notification.message, CARD_WIDTH - 24)

        local bodyHeight = math.max(42, 16 + #lines * lineHeight)

        local cardHeight = HEADER_HEIGHT + bodyHeight + PROGRESS_HEIGHT

        local pos = imgui.ImVec2(x, y)
        local maxPos = imgui.ImVec2(x + CARD_WIDTH, y + cardHeight)

        local headerMax = imgui.ImVec2(x + CARD_WIDTH, y + HEADER_HEIGHT)

        local headerColor = notification.color

        -- Основний фон картки
        draw:AddRectFilled(pos, maxPos, imgui.GetColorU32(BODY_COLOR), CARD_ROUNDING)

        -- Кольорова шапка
        draw:AddRectFilled(pos, headerMax, imgui.GetColorU32(headerColor), CARD_ROUNDING)

        -- Вирівнювання нижніх кутів шапки
        draw:AddRectFilled(imgui.ImVec2(x, y + HEADER_HEIGHT - CARD_ROUNDING), headerMax, imgui.GetColorU32(headerColor), 0)

        -- Заголовок
        draw:AddText(imgui.ImVec2(x + 12, y + 7), 0xFFFFFFFF, notification.title)

        -- Основний текст
        local textY = y + HEADER_HEIGHT + 8

        for _, line in ipairs(lines) do
            draw:AddText(imgui.ImVec2(x + 12, textY), imgui.GetColorU32(TEXT_COLOR), line)

            textY = textY + lineHeight
        end

        -- Фон прогрес-бара
        local progressY = y + cardHeight - PROGRESS_HEIGHT

        local progressMin = imgui.ImVec2(x, progressY)
        local progressMax = imgui.ImVec2(x + CARD_WIDTH, y + cardHeight)

        draw:AddRectFilled(progressMin, progressMax, imgui.GetColorU32(PROGRESS_BG), 2)

        -- Прогрес, який зменшується
        local progress = notification.remaining / notification.lifetime
        progress = math.max(0, math.min(progress, 1))

        if progress > 0 then
            draw:AddRectFilled(progressMin, imgui.ImVec2(x + CARD_WIDTH * progress, y + cardHeight), imgui.GetColorU32(headerColor), 2)
        end

        -- Наступна картка
        y = y + cardHeight + CARD_SPACING
    end
end

-- Видалення всіх сповіщень
function M.clear()
    notifications = {}
end

local notification_frame = imgui.OnFrame(
    function()
        return #notifications > 0
    end,

    function()
        M.render()
    end
)

notification_frame.HideCursor = true
return M