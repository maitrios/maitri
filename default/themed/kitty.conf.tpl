foreground {{ foreground }}
background {{ background }}
selection_foreground {{ selection_foreground }}
selection_background {{ selection_background }}

cursor {{ bright_foreground }}
cursor_text_color {{ background }}

url_color {{ link }}

# Lets a reload change the background opacity, as Glassy windows do, since
# kitty only allows that when this is on from launch.
dynamic_background_opacity yes

active_border_color {{ border_focus }}
inactive_border_color {{ border }}
bell_border_color {{ orange }}

tab_bar_background {{ background }}
active_tab_foreground {{ background }}
active_tab_background {{ accent }}
inactive_tab_foreground {{ comment }}
inactive_tab_background {{ background }}

color0 {{ ansi_black }}
color1 {{ red }}
color2 {{ green }}
color3 {{ yellow }}
color4 {{ blue }}
color5 {{ magenta }}
color6 {{ cyan }}
color7 {{ ansi_white }}
color8 {{ ansi_bright_black }}
color9 {{ bright_red }}
color10 {{ bright_green }}
color11 {{ bright_yellow }}
color12 {{ bright_blue }}
color13 {{ bright_magenta }}
color14 {{ bright_cyan }}
color15 {{ ansi_bright_white }}
