local function openExternalUrl(urlStr, spokenMsg)
  if spokenMsg then
    pcall(function() service.speak(spokenMsg) end)
  end
  local ok = pcall(function()
    local intent = Intent(Intent.ACTION_VIEW, Uri.parse(urlStr))
    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    if service and service.startActivity then
      service.startActivity(intent)
    else
      context.startActivity(intent)
    end
  end)
  if not ok then
    pcall(function()
      local fallbackIntent = Intent(Intent.ACTION_VIEW, Uri.parse(urlStr))
      fallbackIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
      context.startActivity(fallbackIntent)
    end)
  end
end

function showDevelopersDialog()
  developersdlg = dlgCreate(t("Developer & Contact"), {
    ScrollView,
    layout_width = "fill",
    layout_height = "fill",
    backgroundColor = "#0F172A",
    {
      LinearLayout,
      orientation = LinearLayout.VERTICAL,
      layout_width = "fill",
      layout_height = "wrap_content",
      padding = "14dp",
      {
        TextView,
        text = "Quick AI Dictation",
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#38BDF8",
        textSize = 17,
        padding = "8dp",
      },
      {
        TextView,
        text = t("Developer") .. ": Sandeep Ghimeere\n" .. t("Origin") .. ": " .. t("Made in Nepal") .. "\n" .. t("Copyright (c) 2027 Sandeep Ghimeere. All rights reserved.") .. "\n" .. t("Default AI Provider:") .. " Quick Dictate Pro",
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#F8FAFC",
        backgroundColor = "#1E293B",
        textSize = 14,
        padding = "12dp",
      },
      {
        TextView,
        text = "Telegram: @t3b91\nWhatsApp: +9779707832863\n" .. t("Email") .. ": sandeepghimire7000@gmail.com",
        layout_width = "fill",
        layout_height = "wrap_content",
        textColor = "#CBD5E1",
        textSize = 13,
        padding = "10dp",
      },
      btn(t("Join API Telegram Channel"), "#0284C7", function()
        vibrate()
        openExternalUrl("https://t.me/AccessibleAPI123", t("Opening API Telegram Channel"))
        developersdlg.dismiss()
      end),
      btn(t("Join Official Telegram Channel"), "#16A34A", function()
        vibrate()
        openExternalUrl("https://t.me/jieshuohelperinternational", t("Opening Official Telegram Channel"))
        developersdlg.dismiss()
      end),
      btn(t("Contact on Telegram (@t3b91)"), "#2563EB", function()
        vibrate()
        openExternalUrl("https://t.me/t3b91", t("Opening Telegram contact"))
        developersdlg.dismiss()
      end),
      btn(t("Contact on WhatsApp (+9779707832863)"), "#0D9488", function()
        vibrate()
        openExternalUrl("https://wa.me/9779707832863", t("Opening WhatsApp chat"))
        developersdlg.dismiss()
      end),
      btn(t("Contact via Email"), "#7C3AED", function()
        vibrate()
        pcall(function() service.speak(t("Opening email client")) end)
        pcall(function()
          local intent = Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:sandeepghimire7000@gmail.com"))
          intent.putExtra(Intent.EXTRA_SUBJECT, "Quick AI Dictation Support")
          intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
          context.startActivity(intent)
        end)
        developersdlg.dismiss()
      end),
      btn(t("Back"), "#475569", function()
        vibrate()
        developersdlg.dismiss()
      end),
    },
  })
end
