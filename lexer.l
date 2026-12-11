%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "parser.tab.h"

int lex_errors = 0;
%}

%option noyywrap yylineno

%%

"/*"([^*]|\*+[^*/])*\*+"/"   { /* Ignorar comentarios de bloque */ }
"/*"([^*]|\*+[^*/])*         { fprintf(stderr, "[Error Léxico] Línea %d: Comentario sin cerrar\n", yylineno); lex_errors++; }

"charged"                    { return TOK_CHARGED; }
"neutron"                    { return TOK_NEUTRON; }
"AND"                        { return TOK_AND; }
"OR"                         { return TOK_OR; }
"XOR"                        { return TOK_XOR; }
"if"                         { return TOK_IF; }
"orbit"                      { return TOK_ORBIT; }
"warp"                       { return TOK_WARP; }

"=="                         { return TOK_EQ; }
"!="                         { return TOK_NEQ; }
"<="                         { return TOK_LE; }
">="                         { return TOK_GE; }
"<"                          { return TOK_LT; }
">"                          { return TOK_GT; }
"="                          { return TOK_ASSIGN; }
"+"                          { return TOK_PLUS; }
"-"                          { return TOK_MINUS; }
";"                          { return TOK_SEMI; }
":"                          { return TOK_COLON; }
"("                          { return TOK_LPAREN; }
")"                          { return TOK_RPAREN; }

0x[0-9A-F]+                  { yylval.ival = (int)strtol(yytext, NULL, 16); return TOK_NUM; }
0[xX][0-9a-zA-Z_]*           { fprintf(stderr, "[Error Léxico] Línea %d: Literal hexadecimal inválido '%s'\n", yylineno, yytext); lex_errors++; yylval.ival = 0; return TOK_NUM; /* token ficticio: evita error sintáctico en cascada */ }
[0-9]+                      { yylval.ival = atoi(yytext); return TOK_NUM; }

[a-zA-Z_][a-zA-Z0-9_]*       { yylval.sval = strdup(yytext); return TOK_ID; }

[ \t\r\n]+                   { /* Ignorar espacios y saltos de línea */ }

.                            { fprintf(stderr, "[Error Léxico] Línea %d: Carácter no permitido '%s'\n", yylineno, yytext); lex_errors++; }

%%
