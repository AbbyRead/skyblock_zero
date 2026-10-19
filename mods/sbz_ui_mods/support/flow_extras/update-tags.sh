#!/bin/bash
# Usage: update-tags.sh MAJOR MINOR PATCH [REV]
# Force-move MAJOR, MAJOR.MINOR and MAJOR.MINOR.PATCH tags to REV (default HEAD).
case "$4" in
	"") location=HEAD ;;
	*) location=$4 ;;
esac
git tag -f $1 $location
git tag -f $1.$2 $location
git tag -f $1.$2.$3 $location
