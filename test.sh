#!/usr/bin/env bash
# ft_turing — comprehensive test suite
# Usage: ./test.sh

BIN=./ft_turing
PASS=0
FAIL=0
TOTAL=0

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ── helpers ──────────────────────────────────────────────────────────────────

section() { echo -e "\n${CYAN}${BOLD}══ $1 ══${RESET}"; }

# check EXIT CODE
expect_exit() {
    local desc="$1" expected_exit="$2"; shift 2
    TOTAL=$((TOTAL + 1))
    actual_exit=0
    "$@" >/dev/null 2>&1 || actual_exit=$?
    if [ "$actual_exit" -eq "$expected_exit" ]; then
        echo -e "  ${GREEN}✓${RESET}  $desc"
        PASS=$((PASS + 1))
    else
        echo -e "  ${RED}✗${RESET}  $desc  (expected exit $expected_exit, got $actual_exit)"
        FAIL=$((FAIL + 1))
    fi
}

# check that FINAL TAPE contains expected symbol ('y' or 'n') and exits 0
expect_result() {
    local desc="$1" machine="$2" input="$3" expected_sym="$4"
    TOTAL=$((TOTAL + 1))
    output=$("$BIN" "$machine" "$input" 2>&1)
    exit_code=$?
    # last tape line before "Machine halted" — look for the written result symbol
    last_tape=$(echo "$output" | grep -E '^\[' | tail -1)
    if [ "$exit_code" -ne 0 ]; then
        echo -e "  ${RED}✗${RESET}  $desc  (program exited with error: $(echo "$output" | grep '^Error:'))"
        FAIL=$((FAIL + 1))
    elif echo "$last_tape" | grep -q "$expected_sym"; then
        echo -e "  ${GREEN}✓${RESET}  $desc  →  $expected_sym"
        PASS=$((PASS + 1))
    else
        echo -e "  ${RED}✗${RESET}  $desc  (expected '$expected_sym' in last tape: $last_tape)"
        FAIL=$((FAIL + 1))
    fi
}

# check that output (stdout+stderr) matches a grep pattern
expect_output() {
    local desc="$1" pattern="$2"; shift 2
    TOTAL=$((TOTAL + 1))
    output=$("$@" 2>&1)
    if echo "$output" | grep -qE "$pattern"; then
        echo -e "  ${GREEN}✓${RESET}  $desc"
        PASS=$((PASS + 1))
    else
        echo -e "  ${RED}✗${RESET}  $desc  (pattern '$pattern' not found in output)"
        FAIL=$((FAIL + 1))
    fi
}

# check that the tape after halting contains expected chars at the start
expect_tape() {
    local desc="$1" machine="$2" input="$3" pattern="$4"
    TOTAL=$((TOTAL + 1))
    output=$("$BIN" "$machine" "$input" 2>&1)
    exit_code=$?
    if [ "$exit_code" -ne 0 ]; then
        echo -e "  ${RED}✗${RESET}  $desc  (exit $exit_code: $(echo "$output" | grep '^Error:'))"
        FAIL=$((FAIL + 1))
    else
        # Check for pattern in any tape line
        if echo "$output" | grep -qE "$pattern"; then
            echo -e "  ${GREEN}✓${RESET}  $desc"
            PASS=$((PASS + 1))
        else
            echo -e "  ${RED}✗${RESET}  $desc  (pattern '$pattern' not found)"
            FAIL=$((FAIL + 1))
        fi
    fi
}

# ── build check ───────────────────────────────────────────────────────────────

section "BUILD"
if [ ! -f "$BIN" ]; then
    echo -e "  ${YELLOW}⚠${RESET}  Binary not found — running make..."
    make 2>&1
fi
expect_exit "Binary exists and is executable" 0 test -x "$BIN"

# ── usage / help ──────────────────────────────────────────────────────────────

section "USAGE & HELP"
expect_exit     "No args → exit 1"                         1 $BIN
expect_exit     "-h → exit 0"                              0 $BIN -h
expect_exit     "--help → exit 0"                          0 $BIN --help
expect_output   "Help mentions 'jsonfile'"   "jsonfile"      $BIN --help
expect_output   "Help mentions 'input'"      "input"         $BIN --help
expect_output   "Help mentions '-h'"         "\-h"           $BIN --help

# ── error handling ────────────────────────────────────────────────────────────

section "ERROR HANDLING — BAD JSON / MISSING FILE"
expect_exit     "Missing file → exit 1"                    1 $BIN /nonexistent/path.json "1"
expect_exit     "Empty file (bad JSON) → exit 1"           1 $BIN /dev/null "1"
expect_output   "Missing file gives Error message"  "^Error:" $BIN /nonexistent/path.json "1"

section "ERROR HANDLING — INVALID MACHINE DESCRIPTION"
# Build temp invalid machines
TMP=$(mktemp --suffix=.json)

# missing name
cat > "$TMP" <<'EOF'
{"alphabet":["1","."],"blank":".","states":["HALT"],"initial":"HALT","finals":["HALT"],"transitions":{}}
EOF
expect_exit "Missing 'name' field → exit 1" 1 $BIN "$TMP" ""

# blank not in alphabet
cat > "$TMP" <<'EOF'
{"name":"bad","alphabet":["1"],"blank":".","states":["HALT"],"initial":"HALT","finals":["HALT"],"transitions":{}}
EOF
expect_exit "Blank not in alphabet → exit 1" 1 $BIN "$TMP" "1"

# initial not in states
cat > "$TMP" <<'EOF'
{"name":"bad","alphabet":["1","."],"blank":".","states":["HALT"],"initial":"start","finals":["HALT"],"transitions":{}}
EOF
expect_exit "Initial not in states → exit 1" 1 $BIN "$TMP" ""

# finals not subset of states
cat > "$TMP" <<'EOF'
{"name":"bad","alphabet":["1","."],"blank":".","states":["start"],"initial":"start","finals":["HALT"],"transitions":{"start":[{"read":".","to_state":"start","write":".","action":"RIGHT"}]}}
EOF
expect_exit "Final not in states → exit 1" 1 $BIN "$TMP" ""

# duplicate alphabet symbol
cat > "$TMP" <<'EOF'
{"name":"bad","alphabet":["1","1","."],"blank":".","states":["HALT"],"initial":"HALT","finals":["HALT"],"transitions":{}}
EOF
expect_exit "Duplicate alphabet symbol → exit 1" 1 $BIN "$TMP" ""

# transition reads unknown symbol
cat > "$TMP" <<'EOF'
{"name":"bad","alphabet":["1","."],"blank":".","states":["s","HALT"],"initial":"s","finals":["HALT"],"transitions":{"s":[{"read":"X","to_state":"HALT","write":".","action":"RIGHT"}]}}
EOF
expect_exit "Transition reads unknown symbol → exit 1" 1 $BIN "$TMP" ""

# non-final state has no transitions
cat > "$TMP" <<'EOF'
{"name":"bad","alphabet":["1","."],"blank":".","states":["s","HALT"],"initial":"s","finals":["HALT"],"transitions":{}}
EOF
expect_exit "Non-final state with no transitions → exit 1" 1 $BIN "$TMP" ""

rm -f "$TMP"

section "ERROR HANDLING — INVALID INPUT"
expect_exit     "Blank symbol in input → exit 1"           1 $BIN res/unary_add.json "111.11="
expect_output   "Blank in input gives Error message" "^Error:" $BIN res/unary_add.json "111.11="
expect_exit     "Symbol outside alphabet → exit 1"         1 $BIN res/even_zeros.json "001"
expect_output   "Unknown symbol gives Error message" "^Error:" $BIN res/even_zeros.json "001"

section "ERROR HANDLING — MACHINE BLOCKED"
expect_exit     "Machine blocked → exit 1"                 1 $BIN res/unary_add.json "111+11"
expect_output   "Blocked gives 'blocked' message" "blocked"  $BIN res/unary_add.json "111+11"

# ── output format ─────────────────────────────────────────────────────────────

section "OUTPUT FORMAT"
expect_output "Header contains machine name"    "unary_add"  $BIN res/unary_add.json "1+1="
expect_output "Header contains 'Alphabet'"      "Alphabet:"  $BIN res/unary_add.json "1+1="
expect_output "Header contains 'States'"        "States :"   $BIN res/unary_add.json "1+1="
expect_output "Header contains 'Initial'"       "Initial :"  $BIN res/unary_add.json "1+1="
expect_output "Header contains 'Finals'"        "Finals :"   $BIN res/unary_add.json "1+1="
expect_output "Tape lines have bracket format"  "^\[.*<.*>.*\]" $BIN res/unary_add.json "1+1="
expect_output "Tape lines show transition"      ' -> '       $BIN res/unary_add.json "1+1="
expect_output "Halted message shown"  "halted successfully"  $BIN res/unary_add.json "1+1="

# ── machine 1: unary addition ────────────────────────────────────────────────

# count_ones_in_last_tape <machine> <input> <expected_count>
# The last printed tape line shows the tape just before HALT, so the result
# ones are already fully accumulated (only the + sign remains as head).
count_ones_in_last_tape() {
    local desc="$1" machine="$2" input="$3" expected="$4"
    TOTAL=$((TOTAL + 1))
    output=$("$BIN" "$machine" "$input" 2>&1)
    if [ $? -ne 0 ]; then
        echo -e "  ${RED}✗${RESET}  $desc  (program errored)"
        FAIL=$((FAIL + 1)); return
    fi
    last_tape=$(echo "$output" | grep -E '^\[' | tail -1)
    count=$(echo "$last_tape" | tr -cd '1' | wc -c)
    if [ "$count" -eq "$expected" ]; then
        echo -e "  ${GREEN}✓${RESET}  $desc  (found $count ones)"
        PASS=$((PASS + 1))
    else
        echo -e "  ${RED}✗${RESET}  $desc  (expected $expected ones, got $count in: $last_tape)"
        FAIL=$((FAIL + 1))
    fi
}

section "MACHINE 1 — UNARY ADDITION (unary_add.json)"
count_ones_in_last_tape "1+1= → 2 ones (1+1)"      res/unary_add.json "1+1="       2
count_ones_in_last_tape "111+11= → 5 ones (3+2)"   res/unary_add.json "111+11="    5
count_ones_in_last_tape "1+= → 1 one (1+0)"        res/unary_add.json "1+="        1
count_ones_in_last_tape "+111= → 3 ones (0+3)"     res/unary_add.json "+111="      3
count_ones_in_last_tape "1111+1= → 5 ones (4+1)"   res/unary_add.json "1111+1="    5
expect_exit  "1+1= exits 0"            0 $BIN res/unary_add.json "1+1="
expect_exit  "111+11= exits 0"         0 $BIN res/unary_add.json "111+11="

# ── machine 2: palindrome ────────────────────────────────────────────────────

section "MACHINE 2 — PALINDROME (palindrome.json)"
# Accept cases
expect_result "\"\" (empty) → y"          res/palindrome.json ""       "y"
expect_result "\"0\" → y"                 res/palindrome.json "0"       "y"
expect_result "\"1\" → y"                 res/palindrome.json "1"       "y"
expect_result "\"00\" → y"                res/palindrome.json "00"      "y"
expect_result "\"11\" → y"                res/palindrome.json "11"      "y"
expect_result "\"010\" → y"               res/palindrome.json "010"     "y"
expect_result "\"101\" → y"               res/palindrome.json "101"     "y"
expect_result "\"0110\" → y"              res/palindrome.json "0110"    "y"
expect_result "\"10101\" → y"             res/palindrome.json "10101"   "y"
expect_result "\"1001001\" → y"           res/palindrome.json "1001001" "y"
# Reject cases
expect_result "\"01\" → n"               res/palindrome.json "01"      "n"
expect_result "\"10\" → n"               res/palindrome.json "10"      "n"
expect_result "\"10100\" → n"            res/palindrome.json "10100"   "n"
expect_result "\"0100\" → n"             res/palindrome.json "0100"    "n"
expect_result "\"001\" → n"              res/palindrome.json "001"     "n"

# ── machine 3: 0^n 1^n ───────────────────────────────────────────────────────

section "MACHINE 3 — LANGUAGE 0ⁿ1ⁿ (zero_n_one_n.json)"
# Accept cases
expect_result "\"\" (empty = 0⁰1⁰) → y"  res/zero_n_one_n.json ""        "y"
expect_result "\"01\" → y"               res/zero_n_one_n.json "01"       "y"
expect_result "\"0011\" → y"             res/zero_n_one_n.json "0011"     "y"
expect_result "\"000111\" → y"           res/zero_n_one_n.json "000111"   "y"
expect_result "\"00001111\" → y"         res/zero_n_one_n.json "00001111" "y"
# Reject cases
expect_result "\"0\" → n"               res/zero_n_one_n.json "0"        "n"
expect_result "\"1\" → n"               res/zero_n_one_n.json "1"        "n"
expect_result "\"10\" → n"              res/zero_n_one_n.json "10"       "n"
expect_result "\"001\" → n"             res/zero_n_one_n.json "001"      "n"
expect_result "\"011\" → n"             res/zero_n_one_n.json "011"      "n"
expect_result "\"00111\" → n"           res/zero_n_one_n.json "00111"    "n"
expect_result "\"000011\" → n"          res/zero_n_one_n.json "000011"   "n"
expect_result "\"100\" → n"             res/zero_n_one_n.json "100"      "n"
expect_result "\"10\" → n"              res/zero_n_one_n.json "10"       "n"
expect_result "\"0001111\" → n"         res/zero_n_one_n.json "0001111"  "n"

# ── machine 4: 0^2n ──────────────────────────────────────────────────────────

section "MACHINE 4 — LANGUAGE 0²ⁿ / EVEN ZEROS (even_zeros.json)"
# Accept cases
expect_result "\"\" (0 zeros, 0=2×0) → y"  res/even_zeros.json ""         "y"
expect_result "\"00\" (2 zeros) → y"        res/even_zeros.json "00"       "y"
expect_result "\"0000\" (4 zeros) → y"      res/even_zeros.json "0000"     "y"
expect_result "\"000000\" (6 zeros) → y"    res/even_zeros.json "000000"   "y"
expect_result "\"00000000\" (8 zeros) → y"  res/even_zeros.json "00000000" "y"
# Reject cases
expect_result "\"0\" (1 zero) → n"         res/even_zeros.json "0"        "n"
expect_result "\"000\" (3 zeros) → n"      res/even_zeros.json "000"      "n"
expect_result "\"00000\" (5 zeros) → n"    res/even_zeros.json "00000"    "n"
expect_result "\"0000000\" (7 zeros) → n"  res/even_zeros.json "0000000"  "n"

# ── summary ───────────────────────────────────────────────────────────────────

echo -e "\n${BOLD}════════════════════════════════════${RESET}"
echo -e "${BOLD}Results:  ${GREEN}$PASS passed${RESET}  /  ${RED}$FAIL failed${RESET}  /  $TOTAL total"
if [ "$FAIL" -eq 0 ]; then
    echo -e "${GREEN}${BOLD}All tests passed!${RESET}"
    exit 0
else
    echo -e "${RED}${BOLD}$FAIL test(s) failed.${RESET}"
    exit 1
fi
