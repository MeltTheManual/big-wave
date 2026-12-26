cd "$(dirname "$0")/.."; G="python tools/run.py --timeout=60 godot --headless --quit-after 5"
$G res://action/_try/test_told.tscn 2>&1 | grep "SCRIPT\|WRONG\|ALL\|great blow" | cut -c1-170
$G res://action/_try/players.tscn -- --seeds=7,11,23 --limit=300 --who=both,easy --action=hound 2>&1 | grep "SCRIPT\|^player\|^[a-z]* *[0-9]* .*(" | grep -v seed | cut -c1-165; echo ALLDONE
