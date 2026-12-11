all:
	bison -d parser.y
	flex lexer.l
	gcc lex.yy.c parser.tab.c -o compilador

clean:
	rm -f lex.yy.c parser.tab.c parser.tab.h compilador
