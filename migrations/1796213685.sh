echo "Redraw the Cursor editor's icon as Grok Build's mark"

# Icons are drawn from the set's templates on a theme or icon switch, whether
# or not the app is installed, so redraw now rather than at the next switch.
maitri-theme-set-icons || true
