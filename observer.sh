#!/bin/sh
exec sh -c '
    REF_MAIN=8 IMPORT_KIT=4 EXPORT_RAW=2 IS_PRIME=1
    head_identity=".git/HEAD"
    ref_identity="refs/heads/main"
    input="${1:-8}"
    case "$input" in [0-9]|1[0-5]) ;; *) exit 2 ;; esac
    A=$(( (input & REF_MAIN) >> 3 ))
    B=$(( (input & IMPORT_KIT) >> 2 ))
    C=$(( (input & EXPORT_RAW) >> 1 ))
    D=$(( input & IS_PRIME ))
    OR=$(( C | D ))
    AND=$(( B & OR ))
    NOT=$(( ! AND ))
    RESULT=$(( A & NOT ))
    NOT_BOOL=$(( ! RESULT ))
    case "$input" in 8|9|10|11|12) LUT=1 ;; *) LUT=0 ;; esac
    VERIFIED=$(( RESULT == LUT ))
    CWD=$(pwd -P) || exit 3
    export REF_MAIN IMPORT_KIT EXPORT_RAW IS_PRIME A B C D
    export OR AND NOT RESULT NOT_BOOL CWD VERIFIED head_identity ref_identity
    printf "CWD=%s\nHEAD=%s\nREF=%s\nINPUT=%s%s%s%s\nBOOL=%s\nNOT_BOOL=%s\nVERIFIED=%s\n" "$CWD" "$head_identity" "$ref_identity" "$A" "$B" "$C" "$D" "$RESULT" "$NOT_BOOL" "$VERIFIED"
    [ "$VERIFIED" -eq 1 ]
' observer "$@"
