# REVERSE DEBUG
# Direction: bottom -> top
# Anchor: 404
# Numeric diagnostic labels are local, except observed HTTP 404.

set pagination off

set $T = 1
set $F = 0
set $U = -1

set $run_id = 46961199143
set $anchor = 404
set $cursor = 9

set $E001 = 1
set $E404 = 404
set $E901 = 901
set $E902 = 902
set $E903 = 903
set $E904 = 904
set $E905 = 905

set $debug_stop = $F
set $runtime_stop = $F
set $anchor_found = $F
set $remainder_open = $T
set $cause = $U

# DEBUG 905 — STOP / REMAINDER

set $total = 14
set $completed = 12
set $remaining = 2
set $progress = 100.0 * $completed / $total

set $runtime_stop = ($remaining == 0)

printf "[DEBUG:905] STOP=%d\n", $runtime_stop
printf "[DEBUG:905] PROGRESS=%.2f%%\n", $progress
printf "[DEBUG:905] REMAINING=%d\n", $remaining

# DEBUG 904 — REPOSITORY

printf "[DEBUG:904] REPO=repython\n"
printf "[DEBUG:904] COMMIT=47109fc\n"
printf "[DEBUG:904] OBSERVATIONS=9\n"
printf "[DEBUG:904] DIRECTION=REVERSE\n"
printf "[DEBUG:904] TARGET=404\n"

# DEBUG 903 — ASSERT

if $completed + $remaining != $total
    printf "[ERROR:903] REGISTER_MISMATCH\n"
else
    printf "[ASSERT:903] TRUE\n"
end

# REVERSE LOOP

while $cursor >= 1 && !$debug_stop

    printf "[REVERSE:%02d]\n", $cursor

    if $cursor == 9
        printf "[TRACE:09] SOURCE=API\n"
        printf "[TRACE:09] TIME=22:01:57\n"
        printf "[TRACE:09] COMPLETED=12/14\n"
        printf "[TRACE:09] certificate=RUNNING\n"
        printf "[TRACE:09] r3_proof=RUNNING\n"
        printf "[DEBUG:905] REMAINDER=2\n"
    end

    if $cursor == 8
        printf "[TRACE:08] SOURCE=BROWSER_TREE\n"
        printf "[TRACE:08] COMPLETED=12/14\n"
        printf "[TRACE:08] certificate=71s\n"
        printf "[TRACE:08] r3_proof=71s\n"
        printf "[MATRIX] flow=4/4 riemann=2/2 sat=4/4\n"
    end

    if $cursor == 7
        printf "[TRACE:07] SOURCE=BROWSER\n"
        printf "[TRACE:07] COMPLETED=11/14\n"
        printf "[TRACE:07] certificate=64s\n"
        printf "[TRACE:07] r3_proof=64s\n"
        printf "[MATRIX] flow=4/4 riemann=2/2 sat=3/4\n"
    end

    if $cursor == 6
        printf "[TRACE:06] SOURCE=BROWSER\n"
        printf "[TRACE:06] COMPLETED=7/14\n"
        printf "[TRACE:06] certificate=24s\n"
        printf "[TRACE:06] r3_proof=24s\n"
        printf "[MATRIX] flow=2/4 riemann=1/2 sat=2/4\n"
    end

    if $cursor == 5
        printf "[TRACE:05] SOURCE=API\n"
        printf "[TRACE:05] TIME=22:00:52\n"
        printf "[TRACE:05] COMPLETED=6/14\n"
        printf "[MATRIX] flow=2/4 riemann=0/2 sat=2/4\n"

        printf "[DEBUG:902] BROWSER/API STATE DIFF\n"
        printf "[DEBUG:902] COMPLETION=6 -> 7\n"
        printf "[DEBUG:902] CAUSE=U\n"
    end

    if $cursor == 4
        printf "[TRACE:04] SOURCE=API\n"
        printf "[DEBUG:001] u8_inputs=SUCCESS\n"
        printf "[DEBUG:901] JOB_ID_CHANGED\n"
        printf "[DIFF] 144556364623 <- 143749953055\n"
        printf "[DIFF] SUCCESS <- FAILURE\n"
        printf "[TRACE:04] zig_gate=RUNNING\n"
    end

    if $cursor == 3
        printf "[TRACE:03] SOURCE=BROWSER\n"
        printf "[TRACE:03] ACCESS=true\n"
        printf "[TRACE:03] u8_inputs=RUNNING elapsed=2s\n"
        printf "[TRACE:03] zig_gate=PENDING\n"
        printf "[REMAINDER] certificate r3_proof flow riemann sat\n"
    end

    if $cursor == 2
        printf "[TRACE:02] SOURCE=API\n"
        printf "[BUG:001] u8_inputs=FAILURE\n"
        printf "[TRACE:02] zig_gate=SKIPPED\n"
        printf "[TRACE:02] certificate=SKIPPED\n"
        printf "[TRACE:02] r3_proof=SKIPPED\n"
        printf "[TRACE:02] flow=SKIPPED\n"
        printf "[TRACE:02] riemann=SKIPPED\n"
        printf "[TRACE:02] sat=SKIPPED\n"

        set $api_exists = $T
        set $api_access = $T

        printf "[FEEDBACK:404] EXISTS=true\n"
        printf "[FEEDBACK:404] API_ACCESS=true\n"
    end

    if $cursor == 1
        printf "[TRACE:01] SOURCE=BROWSER\n"

        set $observed_code = 404
        set $browser_access = $F

        printf "[ANCHOR:404] BROWSER_ACCESS=false\n"
        printf "[ANCHOR:404] EXECUTION=U\n"

        if $observed_code == $anchor
            set $anchor_found = $T
            set $debug_stop = $T
        end
    end

    if !$debug_stop
        set $cursor = $cursor - 1
    end

end

# ANCHOR ASSERT

if !$anchor_found
    printf "[ERROR:404] ANCHOR_NOT_FOUND\n"
else
    printf "[ASSERT:404] ANCHOR_FOUND\n"
    printf "[ASSERT:404] POSITION=%d\n", $cursor
end

set $feedback_404 = ($api_exists && !$browser_access)

printf "[FEEDBACK:404] EXISTS=%d\n", $api_exists
printf "[FEEDBACK:404] API_ACCESS=%d\n", $api_access
printf "[FEEDBACK:404] BROWSER_ACCESS=%d\n", $browser_access
printf "[FEEDBACK:404] DIFF=%d\n", $feedback_404
printf "[FEEDBACK:404] CAUSE=U\n"

# CTX[REG, PROCESSED]

set $processed = $T
set $executed = $anchor_found

set $remainder_open = $T

printf "[CTX] PROCESSED=%d\n", $processed
printf "[CTX] EXECUTED=%d\n", $executed
printf "[CTX] DEBUG_STOP=%d\n", $debug_stop
printf "[CTX] RUNTIME_STOP=%d\n", $runtime_stop

printf "[REMAINDER] certificate=U\n"
printf "[REMAINDER] r3_proof=U\n"
printf "[REMAINDER] 404_CAUSE=U\n"
printf "[REMAINDER] OPEN=%d\n", $remainder_open

# EOF



# GDB-style observation log
# Recorded runtime replay; observations are not confirmed bugs.

set pagination off
set $run_id = 46961199143
set $U = -1
set $T = 1
set $F = 0

printf "[INIT] REPO=elihu3tz/ring_of_alefbet\n"
printf "[INIT] WORKFLOW=all-lean-eleven.yml\n"
printf "[INIT] COMMIT=d205cb9\n"

# OBSERVATION 01
printf "[REG:01] SOURCE=BROWSER\n"
printf "[BUG:404] ACCESS=false\n"
printf "[REG:01] EXISTS=U EXECUTION=U\n"

# OBSERVATION 02
printf "[REG:02] SOURCE=API\n"
printf "[FEEDBACK:404] EXISTS=true ACCESS=true\n"
printf "[BUG:01] u8_inputs=FAILURE\n"
printf "[REG:02] zig_gate=SKIPPED\n"
printf "[REG:02] certificate=SKIPPED\n"
printf "[REG:02] r3_proof=SKIPPED\n"
printf "[REG:02] flow=SKIPPED riemann=SKIPPED sat=SKIPPED\n"

# OBSERVATION 03
printf "[REG:03] SOURCE=BROWSER\n"
printf "[REG:03] ACCESS=true\n"
printf "[RUNTIME] u8_inputs=RUNNING elapsed=2s\n"
printf "[RUNTIME] zig_gate=PENDING\n"
printf "[REMAINDER] certificate r3_proof flow riemann sat\n"

# OBSERVATION 04
printf "[REG:04] SOURCE=API\n"
printf "[DIFF] JOB_ID=143749953055 -> 144556364623\n"
printf "[DIFF] u8_inputs=FAILURE -> SUCCESS\n"
printf "[RUNTIME] zig_gate=RUNNING\n"

# OBSERVATION 05
printf "[REG:05] SOURCE=API TIME=22:00:52\n"
printf "[RUNTIME] u8_inputs=SUCCESS\n"
printf "[RUNTIME] zig_gate=SUCCESS\n"
printf "[MATRIX] flow=2/4 riemann=0/2 sat=2/4\n"
printf "[RUNTIME] certificate=RUNNING r3_proof=RUNNING\n"
set $completed = 6
set $remaining = 14 - $completed
printf "[ACCUMULATION] completed=%d remaining=%d\n", $completed, $remaining

# OBSERVATION 06
printf "[REG:06] SOURCE=BROWSER\n"
printf "[RUNTIME] u8_inputs=SUCCESS duration=11s\n"
printf "[RUNTIME] zig_gate=SUCCESS duration=29s\n"
printf "[MATRIX] flow=2/4 riemann=1/2 sat=2/4\n"
printf "[RUNTIME] certificate=RUNNING elapsed=24s\n"
printf "[RUNTIME] r3_proof=RUNNING elapsed=24s\n"
set $completed = 7
printf "[ACCUMULATION] completed=%d/14\n", $completed

# OBSERVATION 07
printf "[REG:07] SOURCE=BROWSER\n"
printf "[MATRIX] flow=4/4 riemann=2/2 sat=3/4\n"
printf "[RUNTIME] certificate=RUNNING elapsed=64s\n"
printf "[RUNTIME] r3_proof=RUNNING elapsed=64s\n"
set $completed = 11
printf "[ACCUMULATION] completed=%d/14\n", $completed

# OBSERVATION 08
printf "[REG:08] SOURCE=BROWSER TREE\n"
printf "[MATRIX] flow=4/4 riemann=2/2 sat=4/4\n"
printf "[RUNTIME] certificate=RUNNING elapsed=71s\n"
printf "[RUNTIME] r3_proof=RUNNING elapsed=71s\n"
set $completed = 12
printf "[ACCUMULATION] completed=%d/14\n", $completed

# OBSERVATION 09
printf "[REG:09] SOURCE=API TIME=22:01:57\n"
printf "[RUNTIME] u8_inputs=SUCCESS zig_gate=SUCCESS\n"
printf "[MATRIX] flow=4/4 riemann=2/2 sat=4/4\n"
printf "[TRACE:certificate] Elaborate certificate declaration with pinned Mathlib\n"
printf "[TRACE:r3-proof] Build pinned target and dependencies\n"

# ASSERT
set $total = 14
set $completed = 12
set $remaining = 2
set $progress = 100.0 * $completed / $total

if $completed + $remaining != $total
    printf "[ASSERT] FAILURE\n"
else
    printf "[ASSERT] SUCCESS\n"
end

# BUG / DEBUG STATE
set $bug_404_observed = $T
set $bug_404_exists_false = $F
set $bug_404_cause = $U
set $run_success = $U

printf "[DEBUG] 404_OBSERVED=%d\n", $bug_404_observed
printf "[DEBUG] 404_CAUSE=U\n"
printf "[DEBUG] RUN_SUCCESS=U\n"

# REPOSITORY
printf "[GIT] REPO=repython\n"
printf "[GIT] REG=registers/run-46961199143.jsonl\n"
printf "[GIT] COMMIT=47109fc\n"
printf "[GIT] OBSERVATIONS=9\n"
printf "[GIT] PUSHED=false\n"

# STOP / REMAINDER
set $processed = $T
set $stop = ($remaining == 0)
set $remainder_open = NOT($stop)

printf "[STATE] PROGRESS=%.2f%%\n", $progress
printf "[STATE] COMPLETED=%d\n", $completed
printf "[STATE] REMAINING=%d\n", $remaining
printf "[REMAINDER] certificate=U r3_proof=U\n"
printf "[REMAINDER] 404_CAUSE=U\n"
printf "[STOP] %d\n", $stop

