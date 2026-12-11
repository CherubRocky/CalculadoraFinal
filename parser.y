%code requires {
#ifndef COMPILER_TYPES_H
#define COMPILER_TYPES_H
    typedef enum { TYPE_SIGNED, TYPE_UNSIGNED } DataType;

    typedef struct {
        char place[64];
        DataType type;
        int is_const;
        int const_val;
        int err;   /* 1 si contiene una variable no declarada: evita errores en cascada */
    } ExprVal;
#endif
}

%{
#ifndef COMPILER_TYPES_H
#define COMPILER_TYPES_H
    typedef enum { TYPE_SIGNED, TYPE_UNSIGNED } DataType;

    typedef struct {
        char place[64];
        DataType type;
        int is_const;
        int const_val;
        int err;   /* 1 si contiene una variable no declarada: evita errores en cascada */
    } ExprVal;
#endif

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>

extern int yylex(void);
extern int yylineno;
extern FILE *yyin;
extern int lex_errors;

int syn_errors = 0;
int sem_errors = 0;

void yyerror(const char *s) {
    fprintf(stderr, "[Error Sintáctico] Línea %d: %s\n", yylineno, s);
    syn_errors++;
}

typedef struct {
    char name[64];
    DataType type;
} Symbol;

Symbol symtab[256];
int sym_count = 0;

Symbol* lookup_sym(const char *name) {
    for (int i = 0; i < sym_count; i++) {
        if (strcmp(symtab[i].name, name) == 0) return &symtab[i];
    }
    return NULL;
}

void add_sym(const char *name, DataType type) {
    if (lookup_sym(name)) {
        fprintf(stderr, "[Error Semántico] Línea %d: Variable '%s' redeclarada\n", yylineno, name);
        sem_errors++;
        return;
    }
    strcpy(symtab[sym_count].name, name);
    symtab[sym_count].type = type;
    sym_count++;
}

/* Tabla de etiquetas: un warp puede aparecer antes que su orbit (salto hacia adelante),
   por eso se registra con definida = 0 y se verifica al terminar el análisis. */
typedef struct {
    char name[64];
    int definida;
    int linea_def;
    int linea_uso;   /* línea del primer warp que la usa */
} Label;

Label labtab[256];
int lab_count = 0;

Label* get_label(const char *name) {
    for (int i = 0; i < lab_count; i++) {
        if (strcmp(labtab[i].name, name) == 0) return &labtab[i];
    }
    Label *l = &labtab[lab_count++];
    strcpy(l->name, name);
    l->definida = 0;
    l->linea_def = 0;
    l->linea_uso = 0;
    return l;
}

void define_label(const char *name) {
    Label *l = get_label(name);
    if (l->definida) {
        fprintf(stderr, "[Error Semántico] Línea %d: Etiqueta '%s' ya definida en la línea %d\n",
                yylineno, name, l->linea_def);
        sem_errors++;
        return;
    }
    l->definida = 1;
    l->linea_def = yylineno;
}

void use_label(const char *name) {
    Label *l = get_label(name);
    if (l->linea_uso == 0) l->linea_uso = yylineno;
}

void check_labels(void) {
    for (int i = 0; i < lab_count; i++) {
        if (!labtab[i].definida) {
            fprintf(stderr, "[Error Semántico] Línea %d: warp a la etiqueta '%s', que nunca se define\n",
                    labtab[i].linea_uso, labtab[i].name);
            sem_errors++;
        }
    }
}

char tac_buf[1024][128];
int tac_count = 0;

char asm_buf[2048][128];
int asm_count = 0;

int temp_count = 0;

void emit_tac(const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(tac_buf[tac_count++], 128, fmt, ap);
    va_end(ap);
}

void emit_asm(const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(asm_buf[asm_count++], 128, fmt, ap);
    va_end(ap);
}

void new_temp(char *buf) {
    sprintf(buf, "t%d", temp_count++);
}

const char* type_str(DataType t) {
    return (t == TYPE_SIGNED) ? "charged (signed)" : "neutron (unsigned)";
}

char type_chr(DataType t) {
    return (t == TYPE_SIGNED) ? 's' : 'u';
}

int fits_in_type(int val, DataType t) {
    if (t == TYPE_SIGNED) return (val >= -128 && val <= 127);
    return (val >= 0 && val <= 255);
}

void check_8bit_range(int val) {
    if (val < -128 || val > 255) {
        fprintf(stderr, "[Error Semántico] Línea %d: Constante %d fuera de rango de 8 bits (-128 a 255)\n", yylineno, val);
        sem_errors++;
    }
}

void load_operand(ExprVal op) {
    if (op.is_const) emit_asm("    LDAA #$%02X", op.const_val & 0xFF);
    else             emit_asm("    LDAA %s", op.place);
}

void apply_op_operand(const char *inst, ExprVal op) {
    if (op.is_const) emit_asm("    %s #$%02X", inst, op.const_val & 0xFF);
    else             emit_asm("    %s %s", inst, op.place);
}

/* Un literal 0..127 adopta el tipo del otro operando (si cabe en él) */
void adopt_types(ExprVal a, ExprVal b, DataType *ta, DataType *tb) {
    *ta = a.type;
    *tb = b.type;
    if (a.is_const && fits_in_type(a.const_val, b.type)) *ta = b.type;
    if (b.is_const && fits_in_type(b.const_val, a.type)) *tb = a.type;
}

ExprVal make_arith(ExprVal a, ExprVal b, char op) {
    ExprVal res;
    res.is_const = 0;
    res.const_val = 0;
    res.err = a.err || b.err;
    DataType ta, tb;
    adopt_types(a, b, &ta, &tb);

    if (!res.err && ta != tb) {
        fprintf(stderr, "[Error Semántico] Línea %d: Operación '%c' exige operandos del mismo tipo (%s vs %s)\n",
                yylineno, op, type_str(ta), type_str(tb));
        sem_errors++;
    }
    res.type = ta;
    new_temp(res.place);

    emit_tac("%s (%c) = %s %c %s", res.place, type_chr(res.type), a.place, op, b.place);
    load_operand(a);
    apply_op_operand(op == '+' ? "ADDA" : "SUBA", b);
    emit_asm("    STAA %s", res.place);
    return res;
}

ExprVal make_bitwise(ExprVal a, ExprVal b, const char *op, const char *inst) {
    ExprVal res;
    res.is_const = 0;
    res.const_val = 0;
    res.err = a.err || b.err;
    DataType ta, tb;
    adopt_types(a, b, &ta, &tb);
    res.type = (ta == TYPE_UNSIGNED || tb == TYPE_UNSIGNED) ? TYPE_UNSIGNED : TYPE_SIGNED;
    new_temp(res.place);

    emit_tac("%s (%c) = %s %s %s", res.place, type_chr(res.type), a.place, op, b.place);
    load_operand(a);
    apply_op_operand(inst, b);
    emit_asm("    STAA %s", res.place);
    return res;
}
%}

%define parse.error verbose

%union {
    int ival;
    char *sval;
    DataType dtype;
    ExprVal expr;
}

%token TOK_CHARGED "charged" TOK_NEUTRON "neutron"
%token TOK_AND "AND" TOK_OR "OR" TOK_XOR "XOR"
%token TOK_IF "if" TOK_ORBIT "orbit" TOK_WARP "warp"
%token TOK_EQ "==" TOK_NEQ "!=" TOK_LT "<" TOK_GT ">" TOK_LE "<=" TOK_GE ">="
%token TOK_ASSIGN "=" TOK_PLUS "+" TOK_MINUS "-"
%token TOK_SEMI ";" TOK_COLON ":" TOK_LPAREN "(" TOK_RPAREN ")"
%token <ival> TOK_NUM "número"
%token <sval> TOK_ID "identificador"

%type <dtype> type
%type <expr> expr factor
%type <ival> relop

%left TOK_OR
%left TOK_XOR
%left TOK_AND
%left TOK_PLUS TOK_MINUS
%right UMINUS

%%

program
    : stmt_list
    ;

stmt_list
    : stmt_list stmt
    | /* vacío */
    ;

type
    : TOK_CHARGED { $$ = TYPE_SIGNED; }
    | TOK_NEUTRON { $$ = TYPE_UNSIGNED; }
    ;

stmt
    : type TOK_ID TOK_SEMI {
        add_sym($2, $1);
        free($2);
    }
    | type TOK_ID TOK_ASSIGN expr TOK_SEMI {
        add_sym($2, $1);
        if ($4.is_const) {
            if ($1 == TYPE_UNSIGNED && $4.const_val < 0) {
                fprintf(stderr, "[Error Semántico] Línea %d: No se puede asignar valor negativo (%d) a '%s' (%s)\n",
                        yylineno, $4.const_val, $2, type_str($1));
                sem_errors++;
            }
        } else if (!$4.err && $1 == TYPE_UNSIGNED && $4.type == TYPE_SIGNED) {
            fprintf(stderr, "[Error Semántico] Línea %d: Asignación inválida de signed a unsigned en '%s'\n", yylineno, $2);
            sem_errors++;
        }
        emit_tac("%s = %s", $2, $4.place);
        load_operand($4);
        emit_asm("    STAA %s", $2);
        free($2);
    }
    | TOK_ID TOK_ASSIGN expr TOK_SEMI {
        Symbol *s = lookup_sym($1);
        if (!s) {
            fprintf(stderr, "[Error Semántico] Línea %d: Variable '%s' no declarada\n", yylineno, $1);
            sem_errors++;
        } else {
            if ($3.is_const) {
                if (s->type == TYPE_UNSIGNED && $3.const_val < 0) {
                    fprintf(stderr, "[Error Semántico] Línea %d: No se puede asignar valor negativo (%d) a '%s'\n",
                            yylineno, $3.const_val, $1);
                    sem_errors++;
                }
            } else if (!$3.err && s->type == TYPE_UNSIGNED && $3.type == TYPE_SIGNED) {
                fprintf(stderr, "[Error Semántico] Línea %d: Asignación inválida de signed a unsigned en '%s'\n", yylineno, $1);
                sem_errors++;
            }
        }
        emit_tac("%s = %s", $1, $3.place);
        load_operand($3);
        emit_asm("    STAA %s", $1);
        free($1);
    }
    | TOK_ORBIT TOK_ID TOK_COLON {
        define_label($2);
        emit_tac("%s:", $2);
        emit_asm("%s:", $2);
        free($2);
    }
    | TOK_WARP TOK_ID TOK_SEMI {
        use_label($2);
        emit_tac("goto %s", $2);
        emit_asm("    JMP %s", $2);
        free($2);
    }
    | TOK_IF TOK_LPAREN expr relop expr TOK_RPAREN TOK_WARP TOK_ID TOK_SEMI {
        use_label($8);
        DataType t1, t2;
        adopt_types($3, $5, &t1, &t2);

        if (!$3.err && !$5.err && t1 != t2) {
            fprintf(stderr, "[Error Semántico] Línea %d: Comparación relacional entre tipos distintos (%s y %s)\n",
                    yylineno, type_str(t1), type_str(t2));
            sem_errors++;
        }
        const char *ops[] = {"==", "!=", "<", "<=", ">", ">="};
        const char *br_signed[]   = {"BEQ", "BNE", "BLT", "BLE", "BGT", "BGE"};
        const char *br_unsigned[] = {"BEQ", "BNE", "BLO", "BLS", "BHI", "BHS"};

        emit_tac("if %s %s %s (%c) goto %s", $3.place, ops[$4], $5.place, type_chr(t1), $8);
        load_operand($3);
        apply_op_operand("CMPA", $5);
        emit_asm("    %s %s", (t1 == TYPE_SIGNED) ? br_signed[$4] : br_unsigned[$4], $8);
        free($8);
    }
    | error TOK_SEMI { yyerrok; }
    ;

relop
    : TOK_EQ  { $$ = 0; }
    | TOK_NEQ { $$ = 1; }
    | TOK_LT  { $$ = 2; }
    | TOK_LE  { $$ = 3; }
    | TOK_GT  { $$ = 4; }
    | TOK_GE  { $$ = 5; }
    ;

expr
    : expr TOK_PLUS expr  { $$ = make_arith($1, $3, '+'); }
    | expr TOK_MINUS expr { $$ = make_arith($1, $3, '-'); }
    | expr TOK_AND expr   { $$ = make_bitwise($1, $3, "AND", "ANDA"); }
    | expr TOK_XOR expr   { $$ = make_bitwise($1, $3, "XOR", "EORA"); }
    | expr TOK_OR expr    { $$ = make_bitwise($1, $3, "OR",  "ORAA"); }
    | factor              { $$ = $1; }
    ;

factor
    : TOK_MINUS factor %prec UMINUS {
        ExprVal res;
        res.err = $2.err;
        if ($2.is_const) {
            res.is_const = 1;
            res.const_val = -$2.const_val;
            res.type = (res.const_val < 0) ? TYPE_SIGNED : TYPE_UNSIGNED;
            sprintf(res.place, "%d", res.const_val);
            check_8bit_range(res.const_val);
        } else {
            res.is_const = 0;
            res.const_val = 0;
            res.type = TYPE_SIGNED;
            new_temp(res.place);
            emit_tac("%s (%c) = -%s", res.place, type_chr(res.type), $2.place);
            load_operand($2);
            emit_asm("    NEGA");
            emit_asm("    STAA %s", res.place);
        }
        $$ = res;
    }
    | TOK_NUM {
        ExprVal res;
        res.err = 0;
        res.is_const = 1;
        res.const_val = $1;
        res.type = TYPE_UNSIGNED; /* 0..255: neutron por defecto; si cabe, adopta el tipo del contexto */
        sprintf(res.place, "%d", $1);
        check_8bit_range($1);
        $$ = res;
    }
    | TOK_ID {
        ExprVal res;
        res.is_const = 0;
        res.const_val = 0;
        strcpy(res.place, $1);
        Symbol *s = lookup_sym($1);
        if (!s) {
            fprintf(stderr, "[Error Semántico] Línea %d: Variable '%s' no declarada\n", yylineno, $1);
            sem_errors++;
            res.type = TYPE_SIGNED;
            res.err = 1;
        } else {
            res.type = s->type;
            res.err = 0;
        }
        free($1);
        $$ = res;
    }
    | TOK_LPAREN expr TOK_RPAREN { $$ = $2; }
    ;

%%

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "Uso: %s <archivo.astro>\n", argv[0]);
        return 1;
    }
    yyin = fopen(argv[1], "r");
    if (!yyin) {
        perror("Error al abrir archivo");
        return 1;
    }

    yyparse();
    check_labels();
    fclose(yyin);

    int total_errors = lex_errors + syn_errors + sem_errors;
    if (total_errors > 0) {
        fprintf(stderr, "\nCompilación abortada: %d error(es) encontrado(s) (Léxicos: %d, Sintácticos: %d, Semánticos: %d).\n",
                total_errors, lex_errors, syn_errors, sem_errors);
        return 1;
    }

    printf("=== TABLA DE SÍMBOLOS ===\n");
    for (int i = 0; i < sym_count; i++) {
        printf("  %-10s -> %s\n", symtab[i].name, type_str(symtab[i].type));
    }

    printf("\n=== CÓDIGO DE TRES DIRECCIONES (TAC) ===\n");
    for (int i = 0; i < tac_count; i++) {
        printf("  %s\n", tac_buf[i]);
    }

    printf("\n=== ENSAMBLADOR MOTOROLA 68HC11 ===\n");
    printf("        ORG $0000\n");
    for (int i = 0; i < sym_count; i++) {
        printf("%-8s RMB 1\n", symtab[i].name);
    }
    for (int i = 0; i < temp_count; i++) {
        printf("t%-7d RMB 1\n", i);
    }
    printf("\n        ORG $C000\n");
    for (int i = 0; i < asm_count; i++) {
        printf("%s\n", asm_buf[i]);
    }
    printf("        SWI\n        END\n");

    return 0;
}
