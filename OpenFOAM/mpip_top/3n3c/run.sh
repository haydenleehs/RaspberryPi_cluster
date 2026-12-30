#!/bin/bash
#SBATCH -J simplecar-scale
#SBATCH --exclusive
#SBATCH -o slurm-%j.out
# simpleCar scaling benchmark, one (mesh, layout) case. Node and rank counts come from sbatch
# (submit.sh passes -N and --ntasks-per-node from the folder name, e.g. 3n3c -> -N 3 -n 1/node).
# --exclusive: nothing else runs on these nodes, so idle cores really are idle.
# Built by ../../../make_cases.sh, submitted by ../../../submit.sh, read by ../../../analyze.py.
source /clusterfs/OpenFOAM/OpenFOAM-v2512/etc/bashrc
cd "$SLURM_SUBMIT_DIR"

NP=${SLURM_NTASKS:-1}
TIMING=log.timing
TOTAL=0

now() { date +%s.%N; }

finish() {
    stop_mem_monitor
    printf "%-20s %6.2f s\n" "TOTAL" "$TOTAL" | tee -a "$TIMING"
}

# run_step <label> <logfile> <command...>
# Runs the command, appends "label  secs  exit=rc" to $TIMING, stops the job on failure.
run_step() {
    local label=$1 log=$2; shift 2
    local t0 t1 dt rc
    t0=$(now)
    "$@" > "$log" 2>&1
    rc=$?
    t1=$(now)
    dt=$(awk -v a="$t0" -v b="$t1" 'BEGIN{printf "%.2f", b-a}')
    TOTAL=$(awk -v a="$TOTAL" -v b="$dt" 'BEGIN{printf "%.2f", a+b}')
    printf "%-20s %6.2f s  exit=%d\n" "$label" "$dt" "$rc" | tee -a "$TIMING"
    if [ "$rc" -ne 0 ]; then
        finish
        exit "$rc"
    fi
}

printf "Run: %s  ranks=%s  nodes=%s  per_node=%s  job=%s  host=%s\n" \
    "$(date '+%Y-%m-%d %H:%M:%S')" "$NP" "${SLURM_JOB_NUM_NODES:-1}" "${SLURM_NTASKS_PER_NODE:-1}" \
    "${SLURM_JOB_ID:-none}" "${SLURM_JOB_NODELIST:-$(hostname)}" | tee "$TIMING"

# --- RAM tracking -> log.memory (see mem_monitor.sh), one sampler per node ---
MEMMON="/clusterfs/cases/simpleCar_scaling/mem_monitor.sh"
MEM_T0=$EPOCHREALTIME
rm -f log.memory log.memory.*
if [ "${SLURM_JOB_NUM_NODES:-1}" -gt 1 ]; then
    srun --overlap -N "$SLURM_JOB_NUM_NODES" --ntasks-per-node=1 --cpu-bind=none \
        "$MEMMON" sample log.memory > /dev/null 2>&1 &
else
    "$MEMMON" sample log.memory > /dev/null 2>&1 &
fi
MEM_PID=$!

stop_mem_monitor() {
    [ -n "$MEM_PID" ] || return 0
    kill -TERM "$MEM_PID" 2>/dev/null
    wait "$MEM_PID" 2>/dev/null
    MEM_PID=
    "$MEMMON" report log.memory "$MEM_T0"
}
sleep 1    # idle baseline sample before the first step (not part of TOTAL)

# stamp_iters <command...>: run the solver, pass its output through unchanged, and append
# "<iteration> <epoch seconds, microsecond resolution>" to log.iterclock for every "Time = N"
# line. The timeInfo function object's clock only has whole seconds, too coarse for small meshes.
stamp_iters() {
    "$@" 2>&1 | while IFS= read -r line; do
        printf '%s\n' "$line"
        [[ $line == "Time = "* ]] && printf '%s %s\n' "${line#Time = }" "$EPOCHREALTIME" >> log.iterclock
    done
    return "${PIPESTATUS[0]}"
}

rm -rf processor* postProcessing log.iterclock
if [ "$NP" -gt 1 ]; then
    # record where the ranks actually land (should be SLURM_NTASKS_PER_NODE per node)
    mpirun -np "$NP" hostname 2>&1 | sort | uniq -c > log.placement
    run_step decomposePar log.decomposePar decomposePar -force
    mkdir -p mpip_reports
    srun --overlap -N "$SLURM_JOB_NUM_NODES" --ntasks-per-node=1 --cpu-bind=none --output=log.top.%N top -b -1 -i -w 200 -d 5 &
    TOP_PID=$!
    mpirun -np "$NP" -x LD_PRELOAD=/clusterfs/mpip/lib/libmpiP.so -x MPIP="-k 5 -f mpip_reports" setarch $(uname -m) -R simpleFoam -parallel > log.solver 2>&1
    kill -TERM "$TOP_PID"; wait "$TOP_PID"
else
    hostname > log.placement
    run_step simpleFoam   log.simpleFoam   stamp_iters simpleFoam
fi
finish
rm -rf processor*    # decomposed mesh copies only (no fields are written); keeps NFS tidy
