{
  "name": "maitri",
  "appearance": "{{ mode }}",
  "canvas": "{{ background }}",
  "accent": "{{ accent }}",
  "colors": {
    "chrome": "{{ background }}",
    "toolbar": "{{ background }}",
    "toolbarForeground": "{{ foreground }}",
<<<<<<< HEAD
    "toolbarBorder": "{{ border }}",
    "toolbarControl": "{{ lighter_background }}",
    "toolbarControlForeground": "{{ foreground }}",
    "toolbarControlHover": "{{ mix lighter_background foreground 8% }}",
=======
    "toolbarBorder": "{{ mix background foreground 12% }}",
    "toolbarControl": "{{ background }}",
    "toolbarControlForeground": "{{ foreground }}",
    "toolbarControlHover": "{{ mix background foreground 8% }}",
>>>>>>> upstream

    "surface": "{{ dark_background }}",
    "surfaceRaised": "{{ dark_background }}",
    "surfaceOverlay": "{{ dark_background }}",
    "text": "{{ foreground }}",
<<<<<<< HEAD
    "textMuted": "{{ comment }}",
    "border": "{{ border }}",
    "input": "{{ border }}",
    "focus": "{{ border_focus }}",
    "accentForeground": "{{ background }}",
    "secondary": "{{ lighter_background }}",
    "secondaryForeground": "{{ foreground }}",
    "muted": "{{ lighter_background }}",
    "mutedForeground": "{{ comment }}",
    "placeholder": "{{ comment }}",
    "secondaryLabel": "{{ comment }}",
    "iconMuted": "{{ comment }}",

    "error": "{{ red }}",
    "errorForeground": "{{ red }}",
    "errorSurface": "{{ mix background red 13% }}",
    "warning": "{{ orange }}",
    "warningForeground": "{{ orange }}",
    "warningSurface": "{{ mix background orange 13% }}",
    "update": "{{ accent }}",
    "updateForeground": "{{ accent }}",
    "updateSurface": "{{ mix background accent 13% }}",
=======
    "border": "{{ mix background foreground 12% }}",
    "input": "{{ mix background foreground 40% }}",
    "focus": "{{ accent }}",

    "surface": "{{ background }}",
    "surfaceRaised": "{{ mix background foreground 4% }}",
    "surfaceOverlay": "{{ background }}",
    "secondary": "{{ mix background foreground 8% }}",
    "secondaryForeground": "{{ foreground }}",

    "messageSurface": "{{ mix background foreground 8% }}",
    "messageForeground": "{{ foreground }}",
    "messageActionHover": "{{ mix background foreground 18% }}",

    "sidebar": "{{ background }}",
    "sidebarForeground": "{{ foreground }}",
    "sidebarBorder": "{{ mix background foreground 12% }}",
    "sidebarControlSurface": "{{ mix background foreground 4% }}",
    "sidebarRowHover": "{{ mix background foreground 8% }}",
    "sidebarRowActive": "{{ mix background foreground 18% }}",
    "sidebarRowSelected": "{{ mix background foreground 18% }}",
>>>>>>> upstream

    "accentSurface": "{{ mix background foreground 8% }}",
    "accentSurfaceForeground": "{{ foreground }}",
    "messageSurface": "{{ mix background foreground 6% }}",
    "messageForeground": "{{ foreground }}",
    "messageAction": "{{ accent }}",
    "messageActionForeground": "{{ background }}",
    "messageActionHover": "{{ mix accent foreground 13% }}",

    "codeBackground": "{{ dark_background }}",
    "codeForeground": "{{ foreground }}",

    "searchMatchBackground": "{{ mix background green 32% }}",
    "searchMatchForeground": "{{ foreground }}",
    "searchMatchActiveBackground": "{{ orange }}",
    "searchMatchActiveForeground": "{{ background }}",

    "sidebar": "{{ background }}",
    "sidebarForeground": "{{ foreground }}",
    "sidebarMutedForeground": "{{ comment }}",
    "sidebarControlSurface": "{{ mix background foreground 6% }}",
    "sidebarBorder": "{{ border }}",
    "sidebarRowHover": "{{ mix background foreground 6% }}",
    "sidebarRowActive": "{{ mix background accent 6% }}",
    "sidebarRowSelected": "{{ mix background accent 10% }}",

    "terminalBackground": "{{ background }}",
    "terminalForeground": "{{ foreground }}",
    "terminalCursor": "{{ bright_foreground }}",
    "terminalSelection": "{{ selection }}",
    "terminalScrollbar": "{{ border }}",
    "terminalScrollbarHover": "{{ comment }}"
  }
}
