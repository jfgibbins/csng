git add .

if ! git diff --cached --quiet; then
	git commit -m "Update repository"
	git push
else
	printf 'Contents unchanged; nothing to push.\n'
fi
