#!/bin/bash
# Rounds of the Nav2 tour: stock approach, Lean approach, Lean stop + slowdown, one after the other,
# until the stop time. Run from the worktree root.
#   tour_rounds.sh <results dir> <logs dir> <stop HHMM>
out="$1"; logs="$2"; stop="$3"
mkdir -p "$out" "$logs"
source install/setup.bash
export ROS_DOMAIN_ID=87
round=1
while true; do
  for variant in stock_approach lean_approach lean_stop; do
    if [ "$(date +%H%M)" -ge "$stop" ]; then echo "STOPTIME reached before round $round $variant"; exit 0; fi
    case $variant in
      stock_approach) args="--monitor nav2_collision_monitor --zones approach" ;;
      lean_approach)  args="--monitor roslean_collision_monitor --zones approach" ;;
      lean_stop)      args="--monitor roslean_collision_monitor --zones stop" ;;
    esac
    f="$out/${variant}_$round.txt"
    echo "START round $round $variant $(date +%H:%M:%S)"
    { echo "started $(date '+%Y-%m-%d %H:%M:%S'), load $(sysctl -n vm.loadavg)";
      python3 ros/roslean_demos/gazebo/monitor/nav2_observe.py tour $args --seconds 300 \
        --log "$logs/${variant}_$round.log" 2>&1
      echo "exit $?; ended $(date '+%Y-%m-%d %H:%M:%S'), load $(sysctl -n vm.loadavg)"; } > "$f"
    echo "DONE round $round $variant $(date +%H:%M:%S): $(grep -c . "$f") lines; $(grep -E 'distance driven|^exit' "$f" | tr '\n' ' ')"
    # Anything of the demo left behind would disturb the next run.
    pkill -f "ROS_DOMAIN_ID_MARKER_NONE" 2>/dev/null
    sleep 10
  done
  round=$((round + 1))
done
