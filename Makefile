.PHONY: analysis manuscript paper slides format lint test check clean

analysis:
	Rscript scripts/99_run_all.R

manuscript:
	cd ms && latexmk -xelatex -interaction=nonstopmode -halt-on-error street_sense.tex

paper: analysis
	$(MAKE) manuscript

slides: analysis
	cd present && latexmk -pdf -interaction=nonstopmode -halt-on-error streetsense.tex

format:
	Rscript -e 'styler::style_dir("R"); styler::style_dir("scripts"); styler::style_dir("tests")'

lint:
	Rscript -e 'l <- unlist(lapply(c("R", "scripts", "tests"), lintr::lint_dir), recursive = FALSE); print(l); quit(status = as.integer(length(l) > 0))'
	codespell

test: analysis
	Rscript -e 'testthat::test_dir("tests/testthat", stop_on_failure = TRUE)'

check: paper slides lint test

clean:
	cd ms && latexmk -C street_sense.tex
	cd present && latexmk -C streetsense.tex
	rm -rf data/derived
