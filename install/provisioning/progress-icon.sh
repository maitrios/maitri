# The install progress screen: maitri's heart traced as setup progresses, with
# the percentage, a status line and a tip beneath it.
#
# The ISO install dashboard and first-boot setup (maitri-provision-owner) both
# draw it, so an install that finishes on first boot continues on the screen it
# started on. The ISO vendors this very file out of the runtime package it
# bundles, as it does setup-form.sh, so the two can never draw it differently.
# Each caller keeps its own progress model and hands this the per-mille result.
#
# Sourcing this file only defines functions and state; it never draws.
#
#   progress_icon_layout <tty> <text-width>  measure the console, build the icon
#   progress_icon_static                     clear and draw the trace so far
#   progress_icon_frame <pm> [status] [tip]  ease toward pm and draw one frame
#   progress_icon_finish                     ease to the end and draw it solid
#   progress_icon_pixels <w> <h> [<cw> <ch>] where the solid icon is, in pixels
#
# Frames go to stdout; the caller points that at the console.

PROGRESS_ICON_CSI=$'\033['
PROGRESS_ICON_RESET="${PROGRESS_ICON_CSI}0m"
PROGRESS_ICON_ESCAPE=$'\033''\[[0-9;?]*[A-Za-z]'

# The icon uses half-block glyphs, scaled to the terminal's actual cell aspect
# ratio so the heart keeps its shape. No graphics protocol is needed. The mask
# is icon.txt's 30 x 26 half-block pixel grid, embedded because the ISO vendors
# this file on its own. The trace sweeps the stroke clockwise from the heart's
# bottom tip; regenerate both from icon.txt when the mark changes.
ICON_WIDTH=30
ICON_COLUMN=2
ICON_SCALE=1
ICON_HEIGHT=15
ICON_TOP=1
ICON_LEFT=1
CELL_WIDTH=8
CELL_HEIGHT=16
ICON_STEPS=0
ICON_DRAWN=0
ICON_FRAME=""
ICON_TTY=/dev/tty
ICON_SIZE=""
ICON_COLS=80
ICON_FRAMES=0
ICON_TEXT_WIDTH=78
ICON_TEXT_LIMIT=78
ICON_DISPLAY_PM=0
ICON_TARGET_PM=0
declare -a ICON_ORDER=() ICON_TRACE=() ICON_FILL=()
# maitri's icon on its 15 x 15 grid, a row a line.
ICON_MASK=(
  111111111111111
  100000010000001
  101111110001101
  101000000000101
  101000000000101
  101000000000101
  101000000000101
  111000000000101
  101000000000101
  101000000000101
  101000000000101
  101000000000101
  101111111111101
  100000010000001
  111111110111111
)

# Read the actual character dimensions instead of assuming an 8 x 16 font.
# Desktop terminals expose pixels in their window size. A Linux VT leaves those
# at zero but reports its font through KDFONTOP.
progress_icon_cell_size() {
  python3 - "$1" <<'PY'
import fcntl
import struct
import sys
import termios

with open(sys.argv[1], "r+b", buffering=0) as terminal:
  fd = terminal.fileno()
  rows, cols, width, height = struct.unpack(
    "HHHH", fcntl.ioctl(fd, termios.TIOCGWINSZ, bytes(8)))
  if rows and cols and width and height:
    print(round(width / cols), round(height / rows))
    sys.exit()
  try:
    # KD_FONT_OP_GET with no data pointer fills in only the size, but the
    # kernel refuses with ENOSPC a font larger than the width and height
    # passed in. A plain GET returns fonts up to 32 rows, and none here is
    # wider than 16, so 32 x 32 lets it answer.
    font = bytearray(struct.pack("@5IP", 1, 0, 32, 32, 0, 0))
    fcntl.ioctl(fd, 0x4B72, font)  # KDFONTOP / KD_FONT_OP_GET, no glyph data
    _, _, width, height, _ = struct.unpack_from("@5I", font)
    if width and height:
      print(width, height)
      sys.exit()
  except OSError:
    pass
  print(8, 16)  # Conventional console font when dimensions aren't available.
PY
}

progress_icon_term_size() { stty size 2>/dev/null <"$ICON_TTY" || printf '24 80\n'; }

progress_icon_column() {
  ICON_COLUMN=$(( ($1 * CELL_HEIGHT + CELL_WIDTH) / (2 * CELL_WIDTH) ))
  (( ICON_COLUMN > 0 )) || ICON_COLUMN=1
}

progress_icon_pixel() {
  local pixel="$1"
  if [[ ! -v ICON_TRACE[pixel] ]]; then
    ICON_ORDER+=("$pixel")
    ICON_TRACE[pixel]=${#ICON_ORDER[@]}
  fi
}

progress_icon_build() {
<<<<<<< HEAD
  local scale="$1" x y row base bx by dx dy
  local -a mask=(
    000001111110000000011111100000
    000111111111100001111111111000
    001111111111110011111111111100
    011110000001110111100000011110
    011100000000001111000000001110
    111000000000011110000000000111
    111000000000111001100000000111
    111000000001110001110000000111
    111000000001110001110000000111
    111000000011100000111000000111
    111000000011100000111000000111
    011100000011100000111000001110
    011110000011110001111000011110
    001111000001111111110000111100
    000111000000111111100000111000
    000011100000000000000001110000
    000011110000000000000011110000
    000001111000000000000111100000
    000000111100000000001111000000
    000000011100000000001110000000
    000000001110000000011100000000
    000000001111000000111100000000
    000000000111100001111000000000
    000000000011111111110000000000
    000000000001111111100000000000
    000000000000011110000000000000
  )
  local trace="764 734 704 763 733 703 434 732 404 702 672 731 701 671 641 700 670 433 640 610 669 639 609 403 638 579 608 432 549 578 548 577 373 402 518 547 546 517 516 487 401 515 486 372 485 456 484 455 371 454 425 370 424 423 395 394 342 393 392 341 364 363 340 362 361 333 332 331 300 301 302 310 270 271 272 311 240 312 241 242 210 211 212 180 280 181 182 150 151 281 152 121 122 91 123 282 92 93 62 251 94 63 64 33 65 34 252 221 66 35 5 36 67 6 37 68 222 7 38 69 8 253 39 192 70 9 40 101 223 10 71 41 193 102 72 163 42 103 73 194 164 134 105 135 165 76 106 136 47 166 77 107 48 137 78 19 108 49 20 79 197 50 21 80 51 22 227 81 198 52 23 82 53 24 54 83 228 257 55 84 56 85 229 86 115 258 87 116 117 146 118 259 147 148 177 288 178 179 207 208 289 209 237 290 238 239 267 268 269 318 297 298 299 319 320 327 328 329 358 357 356 350 388 387 349 386 385 348 417 416 415 414 380 446 445 379 444 475 378 474 505 473 409 504 377 503 534 408 502 533 532 563 562 531 438 407 592 561 591 560 437 621 590 651 406 620 650 680 619 649 436 679 709 648 678 708 738 677 707 405 737 435 706 736 766 705 735 765"
  progress_icon_column "$scale"
  ICON_WIDTH=$((30 * ICON_COLUMN))
  ICON_HEIGHT=$((13 * scale))
=======
  local scale="$1" x y row
  progress_icon_column "$scale"
  ICON_SCALE=$scale
  ICON_WIDTH=$((15 * ICON_COLUMN))
  ICON_HEIGHT=$(((15 * scale + 1) / 2))
>>>>>>> upstream
  ICON_ORDER=() ICON_TRACE=() ICON_FILL=()
  ICON_DRAWN=0
  for base in $trace; do
    bx=$((base % 30))
    by=$((base / 30))
    for ((dy=0; dy<scale; dy++)); do
      for ((dx=0; dx<ICON_COLUMN; dx++)); do
        progress_icon_pixel "$(((by * scale + dy) * ICON_WIDTH + bx * ICON_COLUMN + dx))"
      done
    done
  done
  ICON_STEPS=${#ICON_ORDER[@]}
<<<<<<< HEAD
  for ((y=0; y<26 * scale; y++)); do
    row=${mask[y / scale]}
=======
  for ((y=0; y<15 * scale; y++)); do
    row=${ICON_MASK[y / scale]}
>>>>>>> upstream
    for ((x=0; x<ICON_WIDTH; x++)); do
      ICON_FILL[y * ICON_WIDTH + x]=${row:x / ICON_COLUMN:1}
    done
  done
}

progress_icon_cell() {
  local pixel="$1" drawn="$2" solid="$3" upper=0 lower=0 step
  if (( solid )); then
    (( ICON_FILL[pixel] )) && upper=35
    (( ${ICON_FILL[pixel + ICON_WIDTH]:-0} )) && lower=35
  else
    step=${ICON_TRACE[pixel]:-0}
    (( step > 0 )) && upper=90
    (( step > 0 && step <= drawn )) && upper=35
    step=${ICON_TRACE[pixel + ICON_WIDTH]:-0}
    (( step > 0 )) && lower=90
    (( step > 0 && step <= drawn )) && lower=35
  fi
  if (( upper == 0 && lower == 0 )); then
    ICON_FRAME+="${PROGRESS_ICON_RESET} "
  elif (( upper == lower )); then
    ICON_FRAME+="${PROGRESS_ICON_CSI}${upper};49m█"
  elif (( lower == 0 )); then
    ICON_FRAME+="${PROGRESS_ICON_CSI}${upper};49m▀"
  elif (( upper == 0 )); then
    ICON_FRAME+="${PROGRESS_ICON_CSI}${lower};49m▄"
  elif (( upper >= 90 )); then
    ICON_FRAME+="${PROGRESS_ICON_CSI}${upper};$((lower + 10))m▀"
  else
    # The VT reads bright backgrounds (100-107) as normal ones (40-47), so the
    # grey half under a magenta tip would vanish. The bright half is always the
    # foreground: magenta over grey is grey ▄ on magenta.
    ICON_FRAME+="${PROGRESS_ICON_CSI}${lower};$((upper + 10))m▄"
  fi
}

progress_icon_render() {
  local pm="$1" full="${2:-0}" drawn i pixel row col
  drawn=$((pm * ICON_STEPS / 1000))
  ICON_FRAME=""
  if (( full || pm == 1000 )); then
    for ((row=0; row<ICON_HEIGHT; row++)); do
      ICON_FRAME+="${PROGRESS_ICON_CSI}$((ICON_TOP + row));${ICON_LEFT}H"
      for ((col=0; col<ICON_WIDTH; col++)); do
        progress_icon_cell "$((row * 2 * ICON_WIDTH + col))" "$drawn" "$((pm == 1000))"
      done
    done
  else
    # Between layout changes, repaint only newly traced pixels. This keeps the
    # animation cheap even while pacstrap saturates the disk.
    for ((i=ICON_DRAWN; i<drawn; i++)); do
      pixel=${ICON_ORDER[i]}
      row=$((pixel / ICON_WIDTH / 2)) col=$((pixel % ICON_WIDTH))
      ICON_FRAME+="${PROGRESS_ICON_CSI}$((ICON_TOP + row));$((ICON_LEFT + col))H"
      progress_icon_cell "$((row * 2 * ICON_WIDTH + col))" "$drawn" 0
    done
  fi
  printf '%s%s' "$ICON_FRAME" "$PROGRESS_ICON_RESET"
  ICON_DRAWN=$drawn
}

# Set the variable <name> to the columns <text> takes: CJK and fullwidth
# characters take two, so counting characters would center Chinese half its
# width too far right (the installer draws it in kmscon).
# The ranges are written as escapes because editors may normalize a literal
# U+F900 into U+8C48. Outside a UTF-8 locale bash counts bytes, so nothing is
# doubled there.
progress_icon_width() {
  local probe=é narrow wide=
  if (( ${#probe} == 1 )); then
    printf -v narrow '[^\u1100-\u115F\u2E80-\u3029\u3030-\u303E\u3040-\u3098\u309B-\uA4CF\uAC00-\uD7A3\uF900-\uFAFF\uFE10-\uFE19\uFE30-\uFE4F\uFF00-\uFF60\uFFE0-\uFFE6\U0001F300-\U0001F64F\U0001F900-\U0001F9FF\U00020000-\U0003FFFD]'
    wide=${2//$narrow/}
  fi
  printf -v "$1" '%s' $((${#2} + ${#wide}))
}

# Center one line of text, escapes included, across the console the layout
# measured. The text is measured in bash, so drawing a line starts no process.
progress_icon_line() {
  local text="$1" plain pad width
  printf -v plain '%b' "$text"
  while [[ $plain =~ $PROGRESS_ICON_ESCAPE ]]; do
    plain=${plain/"${BASH_REMATCH[0]}"/}
  done
  progress_icon_width width "$plain"
  pad=$(( (ICON_COLS - width) / 2 ))
  (( pad < 0 )) && pad=0
  printf '\r%s2K%*s%b%s\n' "$PROGRESS_ICON_CSI" "$pad" '' "$text" "$PROGRESS_ICON_RESET"
}

# Set the variable <name> to <text>, cut to the text width.
progress_icon_truncate() {
  local text="$2" width="$ICON_TEXT_WIDTH" columns
  (( width < 1 )) && width=1
  progress_icon_width columns "$text"
  if (( columns > width )); then
    # Each character takes at most two columns, so dropping half the excess
    # never cuts too much and a couple of passes reach the width.
    text=${text:0:$((width - 1))}
    progress_icon_width columns "$text"
    while (( columns > width - 1 )); do
      text=${text:0:$((${#text} - (columns - width + 2) / 2))}
      progress_icon_width columns "$text"
    done
    printf -v "$1" '%s…' "$text"
  else
    printf -v "$1" '%s' "$text"
  fi
}

# Pick the largest icon the console fits and center it, with the five text rows
# beneath it, vertically. The text never runs wider than <text-width>, which is
# kept apart from the width the current console leaves, so a console that
# shrinks and grows back shows the full text again.
progress_icon_layout() {
  local rows cols scale=1 top
  ICON_TTY="${1:-/dev/tty}"
  [[ -n ${2:-} ]] && ICON_TEXT_LIMIT=$2
  ICON_SIZE="$(progress_icon_term_size)"
  read -r rows cols <<<"$ICON_SIZE"
  [[ $rows =~ ^[0-9]+$ ]] || rows=24
  [[ $cols =~ ^[0-9]+$ ]] || cols=80
  ICON_COLS=$cols
  read -r CELL_WIDTH CELL_HEIGHT < <(progress_icon_cell_size "$ICON_TTY" 2>/dev/null || printf '8 16\n')
  (( rows >= 31 && cols >= 64 )) && scale=2
  (( rows >= 44 && cols >= 94 )) && scale=3
  progress_icon_column "$scale"
  while (( scale > 1 && 30 * ICON_COLUMN > cols - 4 )); do
    scale=$((scale - 1))
    progress_icon_column "$scale"
  done
  progress_icon_build "$scale"
  top=$(( (rows - ICON_HEIGHT - 5) / 2 ))
  (( top < 0 )) && top=0
  ICON_TOP=$((top + 1))
  ICON_LEFT=$(( (cols - ICON_WIDTH) / 2 + 1 ))
  (( ICON_LEFT < 1 )) && ICON_LEFT=1
  ICON_TEXT_WIDTH=$((cols - 2))
  (( ICON_TEXT_WIDTH > ICON_TEXT_LIMIT )) && ICON_TEXT_WIDTH=$ICON_TEXT_LIMIT
  return 0
}

# Print "<x> <y> <column> <row>": where the last layout put the icon on a
# <width> x <height> pixel console of <cw> x <ch> pixel cells, and the size of
# one square of its 15 x 15 grid. kmscon fills the screen with whole cells and
# centers them. Without the cell, it is taken from that: right only while the
# space left over is less than the rows, which a tall screen's isn't.
progress_icon_pixels() {
  local width=$1 height=$2 cell_width=${3:-} cell_height=${4:-} rows cols half row
  read -r rows cols <<<"$ICON_SIZE"
  (( rows > 0 && cols > 0 && width >= cols && height >= rows )) || return 1
  [[ $cell_width =~ ^[1-9][0-9]*$ ]] || cell_width=$((width / cols))
  [[ $cell_height =~ ^[1-9][0-9]*$ ]] || cell_height=$((height / rows))
  (( cols * cell_width <= width && rows * cell_height <= height )) || return 1
  half=$((ICON_SCALE * cell_height))
  row=$((half / 2))
  (( half % 2 )) && row+=".5"
  printf '%d %d %d %s\n' \
    "$(( (width - cols * cell_width) / 2 + (ICON_LEFT - 1) * cell_width ))" \
    "$(( (height - rows * cell_height) / 2 + (ICON_TOP - 1) * cell_height ))" \
    "$((ICON_COLUMN * cell_width))" "$row"
}

progress_icon_static() {
  local rebuild="${1:-0}"
  if (( rebuild || ICON_STEPS == 0 )) || [[ -z $ICON_SIZE ]]; then
    progress_icon_layout "$ICON_TTY"
  fi
  printf '%s2J%sH' "$PROGRESS_ICON_CSI" "$PROGRESS_ICON_CSI"
  progress_icon_render "$ICON_DISPLAY_PM" 1
}

progress_icon_draw() {
  local status="${1:-}" tip="${2:-}" shown_status="" shown_tip
  progress_icon_render "$ICON_DISPLAY_PM"

  printf '%s%d;1H' "$PROGRESS_ICON_CSI" "$((ICON_TOP + ICON_HEIGHT + 1))"
  progress_icon_line "${PROGRESS_ICON_CSI}35m$((ICON_DISPLAY_PM / 10))%"
  progress_icon_line ""
  if [[ -n $status ]]; then
    progress_icon_truncate shown_status "$status"
    progress_icon_line "${PROGRESS_ICON_CSI}2m$shown_status"
  else
    progress_icon_line ""
  fi
  progress_icon_truncate shown_tip "$tip"
  progress_icon_line "${PROGRESS_ICON_CSI}2m$shown_tip"
  printf '%sJ' "$PROGRESS_ICON_CSI"
}

# Draw one frame toward <pm>, which must never go back. Phase jumps ease over
# several frames, with the percentage following the same position as the trace.
# The status row is blank when no status is given, so the layout never changes
# height. Callers draw ten frames a second while setup works the disk, so a
# frame starts no process except the console size check on every fifth.
progress_icon_frame() {
  local pm="${1:-0}" status="${2:-}" tip="${3:-}" step
  [[ $pm =~ ^[0-9]+$ ]] || pm=$ICON_TARGET_PM
  (( pm > 1000 )) && pm=1000
  (( pm < ICON_TARGET_PM )) && pm=$ICON_TARGET_PM
  ICON_TARGET_PM=$pm
  # The framebuffer can settle late in VMs. Rebuild at the new size, preserving
  # progress, instead of leaving the drawing at the old screen coordinates.
  if (( ICON_FRAMES++ % 5 == 0 )); then
    [[ "$(progress_icon_term_size)" == "$ICON_SIZE" ]] || progress_icon_static 1
  fi
  step=$(( (ICON_TARGET_PM - ICON_DISPLAY_PM + 3) / 4 ))
  ICON_DISPLAY_PM=$((ICON_DISPLAY_PM + step))
  progress_icon_draw "$status" "$tip"
}

# Finish the trace in at most five frames, then draw the icon solid. Only a
# successful run calls this. Fixed steps keep completion crisp (~0.15s) instead
# of crawling asymptotically through the last few percent.
progress_icon_finish() {
  local status="${1:-}" tip="${2:-}" remaining step
  ICON_TARGET_PM=1000
  remaining=$((1000 - ICON_DISPLAY_PM))
  if (( remaining > 0 )); then
    step=$(( (remaining + 4) / 5 ))
    (( step < 50 )) && step=50
    while (( ICON_DISPLAY_PM + step < 1000 )); do
      ICON_DISPLAY_PM=$((ICON_DISPLAY_PM + step))
      progress_icon_draw "$status" "$tip"
      sleep 0.03
    done
  fi
  ICON_DISPLAY_PM=1000
  progress_icon_draw "$status" "$tip"
}
