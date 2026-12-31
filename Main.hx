import sys.io.File;
import sys.FileSystem;

using StringTools;


enum ScopeType {
	GlobalScope; // global
	FuncScope; // functions
	StructScope; // structs
	LoopScope; // loops
	BlockScope; // if elif else
}

enum Token {
    Word(text:String);     // var, func, i64, 100
    Str(text:String);      // str: "Arthur", 'he llo'
    Comment(text:String); // comments
    Scope(obj : MhScope); // Scopes
    
    IntT(obj : MhInt);
    UIntT(obj : MhUInt);
    FloatT(obj : MhFloat);
    IHexT(obj : MhiHex);
    UHexT(obj : MhuHex);
    FHexT(obj : MhfHex);
    FunctionCallT(obj : MhFunctionCall);
    ExprParentesisT(obj : MhExprParentesis);
    ImportT(obj : MhImport);
    ReturnT(obj : MhReturn);
    FuncT(obj : MhFunc);
    StructT(obj : MhStruct);
    ClassT(obj : MhClass);
    IfT(obj : MhIf);
    ForT(obj : MhFor);
    WhileT(obj : MhWhile);
    VarT(obj : MhVar);
    ConstT(obj : MhConst);
    ExpressionT(obj : MhExpression); // expressions
    AssignmentT(obj : MhAssignment);
    
    
    Equal; // =
    Less; // <
    More; // >
    
    Plus; // +
    Minus; // -
    Mul; // *
    Div; // '/'
    
    LCBrace; // {
    RCBrace; // }
    
    LQBrace; // [
    RQBrace; // ]
    
    LParen; // (
    RParen; // )
    
    Dot; // .
    Comma; // ,
    
    Not; // !
    Or; // |
    And; // &
    
    Colon; // :
    CloseEXPR; // ;
    
    EndLine(pos : Int); // end line of text
    EoF; // end file
    
    // keywords
    ImportKw; // import
    AsKw; // as
    VarKw; // var
    ConstKw; // const
    StructKw; // struct
    ClassKw; // class
    ExtendsKw; // extends
    FuncKw; // func
    IfKw; // if
    ElifKw; // elif
    ElseKw; // else
    ForKw; // for
    InKw; // in
    WhileKw; // while
    ReturnKw; // return
    
    Nothing; // idk
}


var default_include_text : String = "#include <stdint.h>
#include <stdint.h>
#include <stdbool.h>
#include <stddef.h>
";

var default_typedef_text : String = "
typedef int8_t   mh_i8;
typedef int16_t  mh_i16;
typedef int32_t  mh_i32;
typedef int64_t  mh_i64;

typedef uint8_t  mh_u8;
typedef uint16_t mh_u16;
typedef uint32_t mh_u32;
typedef uint64_t mh_u64;

typedef float    mh_f32;
typedef double   mh_f64;

typedef bool     mh_bool;
typedef size_t   mh_usize;
typedef ptrdiff_t mh_isize;
typedef void     mh_void;

typedef intptr_t  mh_ipt;
typedef uintptr_t mh_upt;

typedef char mh_char;
";

var func_prefix : String = "mh_func_";
var var_prefix : String = "mh_var_";
var const_prefix : String = "mh_const_";
var type_prefix : String = "mh_";

var int_suffixs : Array<String> = [
	"i8",
	"i16",
	"i32",
	"i64"
];

var uint_suffixs : Array<String> = [
	"u8",
	"u16",
	"u32",
	"u64"
];

var float_suffixs : Array<String> = [
	"f32",
	"f64"
];

var reserved_function_names : Array<String> = [
	"link",
	"real",
	"setraw",
	"usize",
	"isize",
	"void",
	"ipt",
	"upt",
	"void",
	"i8",
	"i16",
	"i32",
	"i64",
	"u8",
	"u16",
	"u32",
	"u64",
	"f32",
	"f64"
];

class Main {
	public static var skip_codes : Array<Int> = [9, 10, 13, 32];
	public static var service_codes : Array<Int> = [58, 59, 60, 61, 62, 45, 43, 42, 47, 40, 41, 91, 93, 123, 125, 44, 46, 33, 38, 124];
	public static var closing : Array<Int> = [34, 39];
	public static var commentary_code : Int = 35;
	
	public static var expr_parse_stop_list : Array<Token> = [StructKw, ClassKw, FuncKw, IfKw, ElifKw, ElseKw, ForKw, WhileKw];
	
	public static inline function error_exit(msg : String) {
		trace(msg);
		Sys.exit(1);
	}
	
    static function main() {file_parser();}
    
    static function file_parser() {
        var path = "main.mh";
		
        if (!FileSystem.exists(path)) {
            trace("Not found: " + path);
            return;
        }
        
        var rawText : String = File.getContent(path);
        var text_source : String = rawText.replace("\r\n", "\n");
        
        var tokens : Array<Token> = lexer(text_source);
        
        var brace_checker_c : Int = global_brace_counter(tokens, LCBrace, RCBrace);
        var brace_checker_q : Int = global_brace_counter(tokens, LQBrace, RQBrace);
        var brace_checker_p : Int = global_brace_counter(tokens, LParen, RParen);
        
        var brace_checker : Int = abs(brace_checker_c) + abs(brace_checker_q) + abs(brace_checker_p);
        
        if (brace_checker != 0) {
        	if (brace_checker_c > 0) {trace('Error : { not closed');}
        	if (brace_checker_c < 0) {trace('Error : } not closed');}
        	if (brace_checker_q > 0) {trace('Error : [ not closed');}
        	if (brace_checker_q < 0) {trace('Error : ] not closed');}
        	if (brace_checker_p > 0) {trace('Error : ( not closed');}
        	if (brace_checker_p < 0) {trace('Error : ) not closed');}
        	Sys.exit(1);
        }
        
        //trace(tokens);
        // mtokens : Array<Token>, stype : ScopeType, prnt : MhScope = null
        tokens = parse_nums(tokens);
        tokens = parse_hexs(tokens);
        //for (i in tokens) {
        //	trace(i);
        //}
        
        var global_scope : MhScope = new MhScope([], GlobalScope);
        var tree : Array<Token> = global_tree_parse(tokens, FuncKw, FuncScope);
        
		tree = functions_parse(tree);
        tree = imports_parse(tree);
        tree = vars_parse(tree);
        tree = consts_parse(tree);
        
        global_scope.tokens = tree;
        global_scope.find_funcs();
        global_scope.find_vars();
        global_scope.find_consts();
        
        global_scope.trace_scope_visibilitys();
        //trace(global_scope.tokens);
        
        var program_source : StringBuf = new StringBuf();
        
        program_source.add(default_include_text);
        program_source.add(default_typedef_text);
        program_source.add('\n');
        
        var funcs_predef : String = global_scope.generate_forward_func_definition();
        
        program_source.add("// Forward Declarations \n");
        program_source.add(funcs_predef);
        
        var string_sources : String = program_source.toString();
        
        File.saveContent("main_test.c", string_sources);
        
  	}
        
	static function lexer(text : String) : Array<Token> {
        var max_len : Int = text.length;
        var cont : Bool = true;
        
        var current_pos : Int = 0;
        
        var tokens : Array<Token> = [];
        
        var end_line_counter : Int = 0;
        
        while (cont) {
        	if (current_pos < max_len) {
        	
        		var current_code : Int = text.charCodeAt(current_pos);
        		var is_contains_service : Bool = service_codes.contains(current_code);
        		var is_contains_skip : Bool = skip_codes.contains(current_code);
        		var is_contains : Bool = is_contains_skip || is_contains_service;
        		
        		if (!is_contains) {
        			var is_contains_closing : Bool = closing.contains(current_code);
        			
        			if (is_contains_closing) {
						var new_pos : Int = to_closing(text, current_pos, max_len, current_code);
        				tokens.push(Str(text.substring(current_pos, new_pos+1)));
        				current_pos = new_pos;
					}
					else {
						var is_commentary : Bool = (current_code == commentary_code);
						
						if (is_commentary) {
							var new_pos : Int = to_end_of_line(text, current_pos, max_len);
        					tokens.push(Comment(text.substring(current_pos, new_pos)));
        					current_pos = new_pos-1;
						}
						else {
        					var new_pos : Int = word_parser(text, current_pos, max_len);
        					var word_raw : String = text.substring(current_pos, new_pos);
        					var raw_token : Token = tokenize_word(word_raw);
        					var trans_token : Token;
        					if (raw_token == Nothing) {
        						trans_token = Word(word_raw);
        					}
        					else {
        						trans_token = raw_token;
        					}
        					tokens.push(trans_token);
        					current_pos = new_pos-1;
        				}
        			}
        		}
        		else {
					if (is_contains_service) {
						tokens.push(tokenize_system(text.charAt(current_pos)));
					}
					else {
						if (current_code == 10) {
							end_line_counter += 1;
							tokens.push(EndLine(end_line_counter));
						}
					}
				}
        	}
        	else {cont = false;}
        	current_pos += 1;
        }
        tokens.push(EoF);
        return tokens;
    }
    
    static inline function word_parser(text : String, position : Int, max_pos : Int) : Int {
    	var cont : Bool = true;
    	var new_pos : Int = position;
    	while (cont) {
    		new_pos += 1;
    		if (new_pos < max_pos) {
	    		var chr : Int = text.charCodeAt(new_pos);
    			if (skip_codes.contains(chr) || service_codes.contains(chr)) {
    					cont = false;
    			}
    		}
    		else {
    			cont = false;
    		}
    	}
    	
    	return new_pos;
    }
    
    static inline function to_closing(text : String, position : Int, max_pos : Int, closing_code : Int) : Int {
    	var cont : Bool = true;
    	var new_pos : Int = position;
    	while (cont) {
    		new_pos += 1;
    		if (new_pos < max_pos) {
	    		var chr : Int = text.charCodeAt(new_pos);
    			if (closing.contains(chr) && chr==closing_code) {
    					cont = false;
    			}
    		}
    		else {
    			cont = false;
    		}
    	}
    	
    	return new_pos;
    }
    
    static inline function to_end_of_line(text : String, position : Int, max_pos : Int) : Int {
    	var cont : Bool = true;
    	var new_pos : Int = position;
    	while (cont) {
    		new_pos += 1;
    		if (new_pos < max_pos) {
	    		var chr : Int = text.charCodeAt(new_pos);
    			if (chr==10) {
    					cont = false;
    			}
    		}
    		else {
    			cont = false;
    		}
    	}
    	
    	return new_pos;
    }
    
    static inline function tokenize_system(text : String) : Token {
    	return switch (text) {
    		case "=": Equal;
    		case "<": Less;
    		case ">": More;
    		case "+": Plus;
    		case "-": Minus;
    		case "*": Mul;
    		case "/": Div;
    		case "{": LCBrace;
    		case "}": RCBrace;
    		case "[": LQBrace;
    		case "]": RQBrace;
    		case "(": LParen;
    		case ")": RParen;
    		case ".": Dot;
    		case ",": Comma;
    		case "!": Not;
    		case "|": Or;
    		case "&": And;
    		case ":": Colon;
    		case ";": CloseEXPR;
    		case _: Nothing;
    	};
    }
    
    static inline function tokenize_word(text : String) : Token {
    	return switch (text) {
    		case "import": ImportKw;
    		case "as": AsKw;
    		case "var": VarKw;
    		case "const": ConstKw;
    		case "struct": StructKw;
    		case "class": ClassKw;
    		case "extends": ExtendsKw;
    		case "func": FuncKw;
    		case "if": IfKw;
    		case "elif": ElifKw;
    		case "else": ElseKw;
    		case "for": ForKw;
    		case "in": InKw;
    		case "while": WhileKw;
    		case "return": ReturnKw;
    		case _: Nothing;
    	};
    }
    
    static inline function global_brace_counter(tokens : Array<Token>, opensym : Token, closesym : Token) : Int {
    	var count : Int = 0;
    	for (i in tokens) {
    		if (i == opensym) {count += 1;}
    		if (i == closesym) {count -= 1;}
    	}
    	return count;
    }

    public static inline function abs(value:Int):Int {
		return value < 0 ? -value : value;
	}
	
	// build tree
	public static function global_tree_parse(tokens : Array<Token>, scope_token : Token, scope_type : ScopeType, parent : MhScope = null, openbrace : Token = LCBrace, closebrace : Token = RCBrace) : Array<Token> {
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var position : Int = 0;
		var new_tokens : Array<Token> = [];
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			var new_position : Int;
			
			if (current_token == scope_token) {
				new_position = toToken(tokens, position, openbrace);
				var inner_scope = get_scope(tokens, new_position, openbrace, closebrace);
				var mhscopeinner : MhScope = new MhScope(inner_scope, scope_type, parent);
				
				for (i in position...new_position) {new_tokens.push(tokens[i]);}
				
				mhscopeinner.pack_scopes();
				new_tokens.push(Scope(mhscopeinner));
				new_position += inner_scope.length+2;
			}
			else {
				new_position = toEndLineToken(tokens, position);
				
				for (i in position...new_position) {new_tokens.push(tokens[i]);}
			}
			
			position = new_position;
			
			
			if (position >= max_l) {
				cont = false;
			}
		}
		
		return new_tokens;
	}
	
	public static inline function toToken(tokens : Array<Token>, position : Int, sym : Token) : Int {
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var new_pos : Int = position;
		
		while (cont) {
			var current_token : Token = tokens[new_pos];
			
			if (current_token == sym) {cont = false;}
			
			new_pos += 1;
			if (new_pos >= max_l) {
				cont = false;
			}
		}
		return new_pos - 1;
	}
	
	public static inline function toEndLineToken(tokens : Array<Token>, position : Int) : Int {
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var new_pos : Int = position;
		
		while (cont) {
			var current_token : Token = tokens[new_pos];
			
			if (current_token.match(EndLine(_))) {cont = false;}
			
			new_pos += 1;
			if (new_pos >= max_l) {
				cont = false;
			}
		}
		return new_pos;
	}
	
	public static inline function toScopeToken(tokens : Array<Token>, position : Int) : Int {
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var new_pos : Int = position;
		
		while (cont) {
			var current_token : Token = tokens[new_pos];
			
			if (current_token.match(Scope(_))) {cont = false;}
			
			new_pos += 1;
			if (new_pos >= max_l) {
				cont = false;
			}
		}
		return new_pos;
	}
	
	public static inline function get_scope(tokens : Array<Token>, position : Int, opensym : Token, closesym : Token) : Array<Token> {
		var scope_tokens : Array<Token> = [];
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var new_pos : Int = position;
		
		var scope_detected : Bool = false;
		var brace_counter : Int = 0;
		
		while (cont) {
			var current_token : Token = tokens[new_pos];
			
			if (current_token == closesym) {
				brace_counter -= 1;
				if (brace_counter == 0) {cont = false; scope_detected = false;}
			}
			
			if (scope_detected) {scope_tokens.push(current_token);}
			
			if (current_token == opensym) {
				if (brace_counter == 0) {scope_detected = true;}
				brace_counter += 1;
			}
			
			new_pos += 1;
			if (new_pos >= max_l) {
				cont = false;
			}
		}
		return scope_tokens;
	}
	
	public static inline function get_expression(tokens : Array<Token>, position : Int) : Array<Token> {
		var expr_tokens : Array<Token> = [];
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var new_pos : Int = position;
		
		while (cont) {
			var current_token : Token = tokens[new_pos];
			
			if (current_token != CloseEXPR) {expr_tokens.push(current_token);}
			else {cont = false;}
			
			
			new_pos += 1;
			if (new_pos >= max_l) {
				cont = false;
			}
		}
		return expr_tokens;
	}
	
	
	public static inline function functions_parse(tokens : Array<Token>, parent : MhScope = null) : Array<Token> {
		var new_tokens : Array<Token> = [];
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var position : Int = 0;
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			if (current_token == FuncKw) {
				var current_func : MhFunc = function_parse(tokens, position, parent);
				new_tokens.push(FuncT(current_func));
				
				position = toScopeToken(tokens, position) - 2;
			}
			else {new_tokens.push(current_token);}
			
			position += 1;
			if (position >= max_l) {
				cont = false;
			}
		}
		
		return new_tokens;
	}
	
	public static inline function function_parse(tokens : Array<Token>, position : Int, parent : MhScope = null) : MhFunc {
		if (tokens[position] != FuncKw) {
			trace('wtf bro (func)');
			Sys.exit(1);
		}
		
		var function_name : Token = tokens[position+1];
		
		if (!function_name.match(Word(_))) {
			trace('Error: wrong func definition, unexpected');
			trace(function_name);
			Sys.exit(1);
		}
		
		if (tokens[position+2] != LParen) {
			trace('ERROR: any function definition must be with parentesis');
			trace('in');
			trace(tokens[position + 1]);
			Sys.exit(1);
		}
		
		var af_parn : Int = to_end_closure(tokens, position+2, LParen, RParen);
		
		if (tokens[af_parn] != Colon) {
			trace('ERROR: any function should be typed, unexpected');
			trace(tokens[af_parn+1]);
			Sys.exit(1);
		}
		
		var function_type : Token = tokens[af_parn+1]; 
		
		if (!function_type.match(Word(_))) {
			trace('ERROR: any function should be typed, unexpected');
			trace(function_type);
			Sys.exit(1);
		}
		
		
		var func_args : Array<MhFuncArg> = [];
		
		if (tokens[position+3] != RParen) {
			var func_args_raw : Array<TokenContainer> = slice_parentesis(tokens, position+2);
			
			for (i in func_args_raw) {
				func_args.push(function_arg_parse(i.tokens));
			}
			
		}
		
		var raw_name : String = word_to_str(function_name);
		var raw_type_name : String = word_to_str(function_type);
		
		var endfnc : MhFunc = new MhFunc(raw_name, raw_type_name, func_args, parent);
		
		return endfnc;
	}
	
	public static inline function function_arg_parse(tokens : Array<Token>) : MhFuncArg {
		var tklen : Int = tokens.length;
		if (tklen == 3) {
			if (tokens[1] != Colon) {
				trace('ERROR: unexpected', tokens[1]);
				trace('in');
				trace(tokens[0], tokens[1], tokens[2]);
				Sys.exit(1);
			}
			
			var nm : String = word_to_str(tokens[0]);
			var tp : String = word_to_str(tokens[2]);
			
			var fnarg : MhFuncArg = new MhFuncArg(nm, tp);
			
			return fnarg;
		}
		if (tklen == 5) {
			if (tokens[1] != Colon) {
				trace('ERROR: unexpected', tokens[1]);
				trace('in');
				trace(tokens[0], tokens[1], tokens[2]);
				Sys.exit(1);
			}
			if (tokens[3] != Equal) {
				trace('ERROR: unexpected', tokens[3]);
				trace('in');
				trace(tokens[0], tokens[1], tokens[2], tokens[3], tokens[4]);
				Sys.exit(1);
			}
			
			var nm : String = word_to_str(tokens[0]);
			var tp : String = word_to_str(tokens[2]);
			
			var fnarg : MhFuncArg = new MhFuncArg(nm, tp, tokens[4]);
			
			return fnarg;
		}
		
		if ((tklen != 3) && (tklen != 5)) {
			trace('ERROR: wrong pattern in function definition args');
			trace ('in');
			trace(tokens);
			Sys.exit(1);
		}
		
		return null;
	}
	
	public static inline function slice_parentesis(tokens : Array<Token>, position : Int) : Array<TokenContainer> {
		if (tokens[position] != LParen) {
			trace('ERROR: parentesis slice');
			Sys.exit(1);
		}
		
		var inside_tokens : Array<Token> = [];
		
		var start_pos : Int = toToken(tokens, position, LParen);
		var end_pos : Int = to_end_closure(tokens, start_pos, LParen, RParen)-1;
		
		for (i in (start_pos + 1)...end_pos) {
			inside_tokens.push(tokens[i]);
		}
		// trace(inside_tokens);
		
		
		inside_tokens.push(Comma);
		var cont = true;
		var new_pos = 0;
		var max_l = inside_tokens.length;
		
		var tk_tokens : Array<TokenContainer> = [];
		
		while(cont) {
			
			var nxt : Int = toToken(inside_tokens, new_pos, Comma);
			var semic : Array<Token> = [];
			for (i in new_pos...nxt) {
				semic.push(inside_tokens[i]);
				new_pos += 1;
			}
			
			var tk : TokenContainer = new TokenContainer(semic);
			tk_tokens.push(tk);
			
			new_pos += 1;
			if (new_pos >= max_l) {
				cont = false;
			}
		}
		
		return tk_tokens;
	}
	
	
	public static inline function ifs_parse(tokens : Array<Token>, parent : MhScope = null) : Array<Token> {
		var new_tokens : Array<Token> = [];
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var position : Int = 0;
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			if (current_token == IfKw) {
				var current_if : MhIf = if_parse(tokens, position, parent);
				new_tokens.push(IfT(current_if));
				
				position = toScopeToken(tokens, position) - 2;
			}
			else {new_tokens.push(current_token);}
			
			position += 1;
			if (position >= max_l) {
				cont = false;
			}
		}
		
		return new_tokens;
	}
	
	public static inline function if_parse(tokens : Array<Token>, position : Int, parent : MhScope = null) : MhIf {
		if (tokens[position] != IfKw) {
			trace('wtf bro (if)');
			Sys.exit(1);
		}
		
		if (tokens[position + 1] != LParen) {
			trace('ERROR: if always must be with parentesis, unexpected');
			trace(tokens[position + 1]);
			Sys.exit(1);
		}
		
		if (tokens[position + 2] == RParen) {
			trace('ERROR: forgotten statement? Empty parentesis in if declaration');
			Sys.exit(1);
		}
		
		var statement_tokens : Array<Token> = [];
		var start_pos : Int = toToken(tokens, position, LParen);
		var end_pos : Int = to_end_closure(tokens, start_pos, LParen, RParen)-1;
		
		for (i in (start_pos + 1)...end_pos) {
			statement_tokens.push(tokens[i]);
		}
		
		var endif : MhIf = new MhIf(statement_tokens, parent);
		
		return endif;
	}
	
	public static inline function whiles_parse(tokens : Array<Token>, parent : MhScope = null) : Array<Token> {
		var new_tokens : Array<Token> = [];
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var position : Int = 0;
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			if (current_token == WhileKw) {
				var current_while : MhWhile = while_parse(tokens, position, parent);
				new_tokens.push(WhileT(current_while));
				
				position = toScopeToken(tokens, position) - 2;
			}
			else {new_tokens.push(current_token);}
			
			position += 1;
			if (position >= max_l) {
				cont = false;
			}
		}
		
		return new_tokens;
	}
	
	public static inline function while_parse(tokens : Array<Token>, position : Int, parent : MhScope = null) : MhWhile {
		if (tokens[position] != WhileKw) {
			trace('wtf bro (while)');
			Sys.exit(1);
		}
		
		if (tokens[position + 1] != LParen) {
			trace('ERROR: while always must be with parentesis, unexpected');
			trace(tokens[position + 1]);
			Sys.exit(1);
		}
		
		if (tokens[position + 2] == RParen) {
			trace('ERROR: forgotten statement? Empty parentesis in while declaration');
			Sys.exit(1);
		}
		
		var statement_tokens : Array<Token> = [];
		var start_pos : Int = toToken(tokens, position, LParen);
		var end_pos : Int = to_end_closure(tokens, start_pos, LParen, RParen)-1;
		
		for (i in (start_pos + 1)...end_pos) {
			statement_tokens.push(tokens[i]);
		}
		
		var endif : MhWhile = new MhWhile(statement_tokens, parent);
		
		return endif;
	}
	
	public static inline function fors_parse(tokens : Array<Token>, parent : MhScope = null) : Array<Token> {
		var new_tokens : Array<Token> = [];
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var position : Int = 0;
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			if (current_token == ForKw) {
				var current_for : MhFor = for_parse(tokens, position, parent);
				new_tokens.push(ForT(current_for));
				
				position = toScopeToken(tokens, position) - 2;
			}
			else {new_tokens.push(current_token);}
			
			position += 1;
			if (position >= max_l) {
				cont = false;
			}
		}
		
		return new_tokens;
	}
	
	public static inline function for_parse(tokens : Array<Token>, position : Int, parent : MhScope = null) : MhFor {
		if (tokens[position] != ForKw) {
			trace('wtf bro (for)');
			Sys.exit(1);
		}
		
		var vari_token : Token = tokens[position + 1];
		
		if (!vari_token.match(Word(_))){
			trace('ERROR: unexpected ', vari_token);
			Sys.exit(1);
		}
		
		if (tokens[position + 2] != InKw) {
			trace('ERROR: unexpected ', tokens[position + 2]);
			trace('expected "in"');
			Sys.exit(1);
		}
		
		if (tokens[position + 3] != LParen) {
			trace('ERROR: unexpected ', tokens[position + 3]);
			trace('expected "("');
			Sys.exit(1);
		}
		
		if (tokens[position + 4] == RParen) {
			trace('ERROR: empty for statement');
			Sys.exit(1);
		}
		
		var tk : Array<TokenContainer> = slice_parentesis(tokens, position+3);
		
		var tkl : Int = tk.length;
		
		if (tkl > 3) {
			trace('ERROR: too many for args');
			Sys.exit(1);
		}
		
		var raw_vari : String = word_to_str(vari_token);
		var nw_fort : MhFor = new MhFor(raw_vari, tk, parent);
		
		return nw_fort;
	}
	
	
	public static inline function imports_parse(tokens : Array<Token>, parent : MhScope = null) : Array<Token> {
		var new_tokens : Array<Token> = [];
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var position : Int = 0;
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			if (current_token == ImportKw) {
				var current_import : MhImport = import_parse(tokens, position, parent);
				new_tokens.push(ImportT(current_import));
				
				position = toToken(tokens, position, CloseEXPR);
			}
			else {new_tokens.push(current_token);}
			
			position += 1;
			if (position >= max_l) {
				cont = false;
			}
		}
		
		return new_tokens;
	}
	
	public static inline function import_parse(tokens : Array<Token>, position : Int, parent : MhScope = null) : MhImport {
		if (tokens[position] != ImportKw) {
			trace('wtf bro (import)');
			Sys.exit(1);
		}
		
		var end_t : Int = toToken(tokens, position, CloseEXPR);
		var path_tokens : Array<Token> = [];
		
		if (tokens[position + 1] == AsKw) {
			trace('wrong import definition');
			Sys.exit(1);
		}
		
		if ( !( tokens[end_t-1].match(Word(_)) ) ) {
			trace('wrong import definition');
			Sys.exit(1);
		}
		
		var path_et : Int;
		var name_t : Token;
		
		if (tokens[end_t-2] == AsKw) {
			path_et = end_t - 2;
			name_t = tokens[end_t - 1];
		}
		else {
			path_et = end_t;
			name_t = Nothing;
		}
		
		
		for (i in (position+1)...path_et) {
			var curr_token = tokens[i];
			var is_valid : Bool = curr_token.match(Word(_)) || (curr_token == Dot);
			if (!is_valid) {
				trace('wrong import definition');
				Sys.exit(1);
			}
			path_tokens.push(curr_token);
		}
		
		var raw_name : String = word_to_str(name_t);
		
		var imp : MhImport = new MhImport(path_tokens, raw_name, parent);
		
		return imp;
	}
	
	
	public static inline function vars_parse(tokens : Array<Token>, parent : MhScope = null) : Array<Token> {
		var new_tokens : Array<Token> = [];
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var position : Int = 0;
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			if (current_token == VarKw) {
				var current_var : MhVar = var_parse(tokens, position, parent);
				new_tokens.push(VarT(current_var));
				
				position = toToken(tokens, position, CloseEXPR);
			}
			else {new_tokens.push(current_token);}
			
			position += 1;
			if (position >= max_l) {
				cont = false;
			}
		}
		
		return new_tokens;
	}

	public static inline function var_parse(tokens : Array<Token>, position : Int, parent : MhScope = null) : MhVar {
		if (tokens[position] != VarKw) {
			trace('wtf bro (var)');
			Sys.exit(1);
		}
		
		var vname : Token = tokens[position + 1];
		
		if ( !vname.match(Word(_)) ) {
			trace('ERROR: unexpected', vname);
			Sys.exit(1);
		}
		
		if (tokens[position + 2] != Colon) {
			trace('ERROR: unexpected', tokens[position + 2]);
			trace('expected ":"');
			Sys.exit(1);
		}
		
		var vtype : Token = tokens[position + 3];
		
		if ( !vtype.match(Word(_)) ) {
			trace('ERROR: unexpected', vtype);
			Sys.exit(1);
		}
		
		var st : Int = position + 4;
		var adec : Token = tokens[st];
		
		var is_eq : Bool = (adec == Equal);
		var is_valid : Bool = is_eq || (adec == CloseEXPR);
		
		var deft : Array<Token> = [];
		
		if (is_valid) {
			if (is_eq) {
				if (tokens[position + 5] == CloseEXPR) {
					trace('ERROR: empty var definition');
					Sys.exit(1);
				}
				
				var et : Int = toToken(tokens, position, CloseEXPR);
				for (i in (st+1)...et) {
					deft.push(tokens[i]);
				}
			}
		}
		else {
			trace('ERROR: unexpected', adec);
			Sys.exit(1);
		}
		
		var raw_name : String = word_to_str(vname);
		var raw_type_name : String = word_to_str(vtype);
		
		var evar : MhVar = new MhVar(raw_name, raw_type_name, deft, parent);
		
		return evar;
	}
	
	public static inline function consts_parse(tokens : Array<Token>, parent : MhScope = null) : Array<Token> {
		var new_tokens : Array<Token> = [];
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var position : Int = 0;
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			if (current_token == ConstKw) {
				var current_const : MhConst = const_parse(tokens, position, parent);
				new_tokens.push(ConstT(current_const));
				
				position = toToken(tokens, position, CloseEXPR);
			}
			else {new_tokens.push(current_token);}
			
			position += 1;
			if (position >= max_l) {
				cont = false;
			}
		}
		
		return new_tokens;
	}

	public static inline function const_parse(tokens : Array<Token>, position : Int, parent : MhScope = null) : MhConst {
		if (tokens[position] != ConstKw) {
			trace('wtf bro (const)');
			Sys.exit(1);
		}
		
		var vname : Token = tokens[position + 1];
		
		if ( !vname.match(Word(_)) ) {
			trace('ERROR: unexpected', vname);
			Sys.exit(1);
		}
		
		if (tokens[position + 2] != Colon) {
			trace('ERROR: unexpected', tokens[position + 2]);
			trace('expected ":"');
			Sys.exit(1);
		}
		
		var vtype : Token = tokens[position + 3];
		
		if ( !vtype.match(Word(_)) ) {
			trace('ERROR: unexpected', vtype);
			Sys.exit(1);
		}
		
		var st : Int = position + 4;
		var adec : Token = tokens[st];
		
		var is_eq : Bool = (adec == Equal);
		
		var deft : Array<Token> = [];
		
		if (adec == CloseEXPR) {
			trace('ERROR: const must be initialized');
			Sys.exit(1);
		}
		
		if (is_eq) {
			if (tokens[position + 5] == CloseEXPR) {
				trace('ERROR: empty const definition');
				Sys.exit(1);
			}
			
			var et : Int = toToken(tokens, position, CloseEXPR);
			for (i in (st+1)...et) {
				deft.push(tokens[i]);
			}
		}
		else {
			trace('ERROR: unexpected', adec);
			Sys.exit(1);
		}
		
		var raw_name : String = word_to_str(vname);
		var raw_type_name : String = word_to_str(vtype);
		var evar : MhConst = new MhConst(raw_name, raw_type_name, deft, parent);
		
		return evar;
	}


	public static inline function returns_parse(tokens : Array<Token>, parent : MhScope = null) : Array<Token> {
		var new_tokens : Array<Token> = [];
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var position : Int = 0;
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			if (current_token == ReturnKw) {
				var current_return : MhReturn = return_parse(tokens, position, parent);
				new_tokens.push(ReturnT(current_return));
				
				position = toToken(tokens, position, CloseEXPR);
			}
			else {new_tokens.push(current_token);}
			
			position += 1;
			if (position >= max_l) {
				cont = false;
			}
		}
		
		return new_tokens;
	}

	public static inline function return_parse(tokens : Array<Token>, position : Int, parent : MhScope = null) : MhReturn {
		if (tokens[position] != ReturnKw) {
			trace('wtf bro (return)');
			Sys.exit(1);
		}
		
		if (tokens[position+1] == CloseEXPR) {
			trace('ERROR: empty return');
			Sys.exit(1);
		}
		
		var ert : Int = toToken(tokens, position, CloseEXPR);
		var rtt : Array<Token> = [];
		
		for (i in (position+1)...ert) {
			rtt.push(tokens[i]);
		}
		
		var rtk : MhReturn = new MhReturn(rtt, parent);
		
		return rtk;
		
	}


	
	public static inline function expressions_parse(tokens : Array<Token>, parent : MhScope = null) : Array<Token> {
		var new_tokens : Array<Token> = [];
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var position : Int = 0;
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			if ( !(is_ast_token(current_token) || current_token.match(EndLine(_))) ) {
				if ( is_assignment(tokens, position) ) {
					var current_assi : MhAssignment = assignment_parse(tokens, position, parent);
					new_tokens.push(AssignmentT(current_assi));
				}
				else {
					var current_expr : MhExpression = expression_parse(tokens, position, parent);
					new_tokens.push(ExpressionT(current_expr));
				}
				
				position = toToken(tokens, position, CloseEXPR);
			}
			else {new_tokens.push(current_token);}
			
			position += 1;
			if (position >= max_l) {
				cont = false;
			}
		}
		
		return new_tokens;
	}
	
	public static inline function expression_parse(tokens : Array<Token>, position : Int, parent : MhScope = null) : MhExpression {
		var end_expr_pos : Int = toToken(tokens, position, CloseEXPR);
		var end_tokens : Array<Token> = [];
		
		for (i in position...end_expr_pos) {
			end_tokens.push(tokens[i]);
		}
		
		var expr : MhExpression = new MhExpression(end_tokens, parent);
		
		return expr;
	}
	
	public static inline function assignment_parse(tokens : Array<Token>, position : Int, parent : MhScope = null) : MhAssignment {
		var assi_pos : Int = to_assignment(tokens, position);
		var assi_end_pos : Int = assi_pos + 1;
		var assi_mod : Token = Nothing;
		
		if (is_assignment_has_mod(tokens, assi_pos)) {
			assi_pos -= 1;
			assi_mod = tokens[assi_pos];
		}
		
		var end_expr_pos : Int = toToken(tokens, position, CloseEXPR);
		
		var left_tokens : Array<Token> = [];
		
		for (i in position...assi_pos) {
			left_tokens.push(tokens[i]);
		}
		
		
		var right_tokens : Array<Token> = [];
		
		for (i in assi_end_pos...end_expr_pos) {
			right_tokens.push(tokens[i]);
		}
		
		var eassi : MhAssignment = new MhAssignment(left_tokens, right_tokens, assi_mod, parent);
		
		return eassi;
	}
	
	public static inline function is_assignment(tokens : Array<Token>, position : Int) : Bool {
		if (is_ast_token(tokens[position])) {
			trace('wtf bro (is assignment)');
			Sys.exit(1);
		}
		
		var assig_count : Int = 0;
		
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			if (is_ast_token(current_token)) {
				trace('ERROR: missing ";"');
				Sys.exit(1);
			}
			
			if (current_token == Equal) {
				if ( is_assignment_symbol(tokens, position) ) {
					assig_count += 1;
				}
			}
			
			if (current_token == CloseEXPR) {
				cont = false;
			}
			
			position += 1;
			if (position >= max_l) {
				cont = false;
			}
		}
		
		if (assig_count > 1) {
			trace('ERROR: multiple assignment');
			Sys.exit(1);
		}
		
		return (assig_count == 1);
	}
	
	public static inline function to_assignment(tokens : Array<Token>, position : Int) : Int {
		if (is_ast_token(tokens[position])) {
			trace('wtf bro (to assignment)');
			Sys.exit(1);
		}
		
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var assig_pos : Int = 0;
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			if (current_token == Equal) {
				if ( is_assignment_symbol(tokens, position) ) {
					assig_pos = position;
				}
			}
			
			if (current_token == CloseEXPR) {
				cont = false;
			}
			
			position += 1;
			if (position >= max_l) {
				cont = false;
			}
		}
		
		return assig_pos;
	}

	public static inline function is_assignment_symbol(tokens : Array<Token>, position : Int) {
		if (tokens[position] != Equal) {
			trace('wtf bro (is assignment symbol)');
			Sys.exit(1);
		}
		
		var prev_sym : Token = tokens[position - 1];
		
		var is_equal : Bool = (prev_sym == Equal);
		var is_future_equal : Bool = (tokens[position + 1] == Equal);
		var is_less : Bool = (prev_sym == Less);
		var is_more : Bool = (prev_sym == More);
		var is_not : Bool = (prev_sym == Not);
		
		
		return !(is_equal || is_less || is_more || is_not || is_future_equal);
	}
	
	public static inline function is_assignment_has_mod(tokens : Array<Token>, position : Int) {
		if (tokens[position] != Equal) {
			trace('wtf bro (is assignment symbol mod)');
			Sys.exit(1);
		}
		
		var prev_sym : Token = tokens[position - 1];
		
		var is_plus : Bool = (prev_sym == Plus);
		var is_minus : Bool = (prev_sym == Minus);
		var is_mul : Bool = (prev_sym == Mul);
		var is_div : Bool = (prev_sym == Div);
		
		return is_plus || is_minus || is_mul || is_div;
	}
	
	public static inline function is_ast_token(token : Token) : Bool {
    	var is_comm : Bool = token.match(Comment(_));
    	var is_scop : Bool = token.match(Scope(_));
    	var is_impo : Bool = token.match(ImportT(_));
    	var is_retu : Bool = token.match(ReturnT(_));
    	var is_func : Bool = token.match(FuncT(_));
    	var is_stru : Bool = token.match(StructT(_));
    	var is_clas : Bool = token.match(ClassT(_));
    	var is_ifto : Bool = token.match(IfT(_));
    	var is_fort : Bool = token.match(ForT(_));
    	var is_whil : Bool = token.match(WhileT(_));
    	var is_vart : Bool = token.match(VarT(_));
    	var is_cons : Bool = token.match(ConstT(_));
    	var is_expr : Bool = token.match(ExpressionT(_));
    	var is_assi : Bool = token.match(AssignmentT(_));
    	var is_else : Bool = (token == ElseKw);
    	var is_elif : Bool = (token == ElifKw);
    	var is_eoft : Bool = (token == EoF);
    	
    	return is_comm || is_scop || is_impo || is_retu || is_func || is_stru || is_clas || is_ifto || is_fort || is_whil || is_vart || is_cons || is_expr || is_assi || is_eoft || is_else || is_elif;
	}
	
	public static inline function to_end_closure(tokens : Array<Token>, position : Int, opensym : Token, closesym : Token) : Int {
		if (tokens[position] != opensym) {
			trace('wtf bro (cl)');
			Sys.exit(1);
		}
		
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var new_pos : Int = position;
		var pr_counter : Int = 0;
		
		while (cont) {
			var current_token : Token = tokens[new_pos];
			
			if (current_token == opensym) {
				pr_counter += 1;
			}
			if (current_token == closesym) {
				pr_counter -= 1;
			}
			
			if (pr_counter == 0) {
				cont = false;
			}
			
			new_pos += 1;
			if (new_pos >= max_l) {
				cont = false;
			}
		}
		
		
		return new_pos;
	}
	
	public static inline function is_int(str : String) : Bool {
		var is_only_int : Bool = false;
		var int_count : Int = 0;
		var not_int_count : Int = 0;
		
		for (i in 0...str.length) {
			var current_code : Int = str.charCodeAt(i);
			
			if ((current_code >= 48) && (current_code <= 57)) {
				int_count += 1;
			}
			else {
				not_int_count += 1;
			}
		}
		
		if (int_count > 0) {
			if (not_int_count == 0) {
				is_only_int = true;
			}
		}
		
		return is_only_int;
	}
	
	public static inline function is_hex_part(str : String) : Bool {
		var is_only_hp : Bool = false;
		var hp_count : Int = 0;
		var not_hp_count : Int = 0;
		
		for (i in 0...str.length) {
			var current_code : Int = str.charCodeAt(i);
			
			var is_num_code : Bool = (current_code >= 48) && (current_code <= 57);
			var is_let_code : Bool = (current_code >= 97) && (current_code <= 102);
			var is_blet_code : Bool = (current_code >= 65) && (current_code <= 70);
			
			if (is_num_code || is_let_code || is_blet_code) {
				hp_count += 1;
			}
			else {
				not_hp_count += 1;
			}
		}
		
		if (hp_count > 0) {
			if (not_hp_count == 0) {
				is_only_hp = true;
			}
		}
		
		return is_only_hp;
	}
	
	public static inline function is_hex(str : String) : Bool {
		var strlen : Int = str.length;
		if (strlen < 3) {
			return false;
		}
		
		var first_sym_code : Int = str.charCodeAt(0);
		var second_sym_code : Int = str.charCodeAt(1);
		
		var is_first_0 : Bool = first_sym_code == 48;
		var is_second_xX : Bool = (second_sym_code | 32) == 120;
		
		var is_prefix : Bool = is_first_0 && is_second_xX;
		
		if (!is_prefix) {
			return false;
		}
		
		var after_prefix : String = str.substring(2, str.length);
		
		return is_hex_part(after_prefix);
	}
	
	public static inline function is_upper(chr : String) : Bool {
		return (chr != chr.toLowerCase()) && (chr == chr.toUpperCase());
	}
	
	public static inline function is_lower(chr : String) : Bool {
		return (chr != chr.toUpperCase()) && (chr == chr.toLowerCase());
	}
	
	public static inline function sym_has_reg(chr : String) : Bool {
		var upper_test : Bool = is_upper(chr);
		var lower_test : Bool = is_lower(chr);
		
		return upper_test || lower_test;
	}
	
	public static inline function is_ptr_type(str : String, is_first_upper : Bool) : Bool {
		var strlen : Int = str.length;
		
		if (strlen < 4) {
			return false;
		}
		
		var res_str : String = str.charAt(strlen - 3) + str.charAt(strlen - 2) + str.charAt(strlen - 1);
		
		var ptr_str : String = "ptr";
		if (is_first_upper) {
			ptr_str = "Ptr";
		}
		
		if (res_str != ptr_str) {
			return false;
		}
		
		return true;
	}
	
	public static inline function generate_type(str : String) : String {
		var first_type_sym : String = str.charAt(0);
			
		if (!sym_has_reg(first_type_sym)) {
			error_exit('ERROR: only (letter, not a digit or symbol) allowed in first type charater');
		}
		
		var is_first_sym_upper : Bool = is_upper(first_type_sym);
		
		var result_type_str : String = str;
		
		if (is_ptr_type(str, is_first_sym_upper)) {
			result_type_str = get_pure_type(str);
			result_type_str += "*";
		}
		
		return type_prefix + result_type_str;
	}
	
	public static inline function get_pure_type(str : String) : String {
		return str.substring(0, str.length - 3);
	}
	
	public static inline function is_int_suffix(str : String) : Bool {
		return int_suffixs.contains(str);
	}
	
	public static inline function is_uint_suffix(str : String) : Bool {
		return uint_suffixs.contains(str);
	}
	
	public static inline function is_float_suffix(str : String) : Bool {
		return float_suffixs.contains(str);
	}
	
	public static function get_bit_from_type(str : String) : Int {
		var strnum : String = str.substring(1, str.length);
		
		switch strnum {
			case "2":
				return 2;
			case "4":
				return 4;
			case "8":
				return 8;
			case "16":
				return 16;
			case "32":
				return 32;
			case "64":
				return 64;
			case "128":
				return 128;
			case "256":
				return 256;
			case "512":
				return 512;
			case "1024":
				return 1024;
			default:
				error_exit("wtf, bro : get bit type");
		}
		
		return 0;
	}
	
	public static inline function parse_hexs(tokens : Array<Token>) : Array<Token> {
		var new_tokens : Array<Token> = [];
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var position : Int = 0;
		
		if (max_l == 0) {cont = false;}
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			if (current_token.match(Word(_))) {
				var result : String = switch (current_token) {
    				case Word(nm): nm;
    				default: null;
				};
				
				var is_first_hex : Bool = is_hex(result);
				var is_second_dot : Bool = false;
				var is_third_int_suffix : Bool = false;
				var is_third_uint_suffix : Bool = false;
				var is_third_float_suffix : Bool = false;
				
				var dot_pos : Int = position + 1;
				if (dot_pos < max_l) {
					if (tokens[dot_pos] == Dot) {
						is_second_dot = true;
					}
				}
				
				var suffix_pos : Int = position + 2;
				var result_2 : String = '';
				
				if (suffix_pos < max_l) {
					var suffix_token : Token = tokens[suffix_pos];
					result_2 = switch (suffix_token) {
    					case Word(sf): sf;
    					default: null;
					};
					
					is_third_int_suffix = is_int_suffix(result_2);
					is_third_uint_suffix = is_uint_suffix(result_2);
					is_third_float_suffix = is_float_suffix(result_2);
				}
				
				if (is_first_hex) {
					if (is_second_dot) {
						if (is_third_int_suffix) {
							var type_bit_count : Int = get_bit_from_type(result_2);
							var new_ihex : MhiHex = new MhiHex(result, type_bit_count, result_2);
							new_tokens.push(IHexT(new_ihex));
							position += 2;
						}
						else if (is_third_uint_suffix) {
							var type_bit_count : Int = get_bit_from_type(result_2);
							var new_uhex : MhuHex = new MhuHex(result, type_bit_count, result_2);
							new_tokens.push(UHexT(new_uhex));
							position += 2;
						}
						else if (is_third_float_suffix) {
							error_exit("ERROR: float hex is not supported now, sorry");
						}
						else {
							error_exit("ERROR: any hex should be typed, missing suffix");
						}
					}
					else {
						error_exit("ERROR: any hex should be typed, missing suffix (hex)");
					}
				}
				else {
					new_tokens.push(current_token);
				}
			}
			else {
				new_tokens.push(current_token);
			}
			
			position += 1;
			if (position >= max_l) {
				cont = false;
			}
		}
		
		return new_tokens;
	}
	
	public static inline function parse_nums(tokens : Array<Token>) : Array<Token> {
		var new_tokens : Array<Token> = [];
		var cont : Bool = true;
		var max_l : Int = tokens.length;
		var position : Int = 0;
		
		if (max_l == 0) {cont = false;}
		
		while (cont) {
			var current_token : Token = tokens[position];
			
			if (current_token.match(Word(_))) {
				var result : String = switch (current_token) {
    				case Word(nm): nm;
    				default: null;
				};
				
				var is_first_int : Bool = is_int(result);
				var is_second_dot : Bool = false;
				var is_third_int : Bool = false;
				var is_third_int_suffix : Bool = false;
				var is_third_uint_suffix : Bool = false;
				var is_third_float_suffix : Bool = false;
				var is_fourth_dot : Bool = false;
				var is_fifth_float_suffix : Bool = false;
				
				var result_2 : String = "";
				var result_3 : String = "";
				
				var dot_pos : Int = position + 1;
				if (dot_pos < max_l) {
					if (tokens[dot_pos] == Dot) {
						is_second_dot = true;
					}
				}
				
				var third_pos : Int = position + 2;
				if (third_pos < max_l) {
					var third_token : Token = tokens[third_pos];
					
					if (third_token.match(Word(_))) {
						result_2 = switch (third_token) {
    						case Word(nm): nm;
    						default: null;
						};
						
						is_third_int = is_int(result_2);
						is_third_int_suffix = is_int_suffix(result_2);
						is_third_uint_suffix = is_uint_suffix(result_2);
						if (is_float_suffix(result_2)) {
							is_third_float_suffix = true;
						}
					}
				}
				
				var dot_2_pos : Int = position + 3;
				if (dot_2_pos < max_l) {
					if (tokens[dot_2_pos] == Dot) {
						is_fourth_dot = true;
					}
				}
				
				var fifth_pos : Int = position + 4;
				if (fifth_pos < max_l) {
					var fifth_token : Token = tokens[fifth_pos];
					//trace(fifth_token);
					if (fifth_token.match(Word(_))) {
						result_3 = switch (fifth_token) {
    						case Word(nm): nm;
    						default: null;
						};
						//trace(result_3);
						if (is_float_suffix(result_3)) {
							is_fifth_float_suffix = true;
						}
					}
				}
				
				if (is_first_int) {
					//trace(result, result_2, result_3);
					//trace(is_second_dot, is_third_float_suffix, is_fourth_dot, is_fifth_float_suffix);
					if (is_second_dot) {
						if (is_third_float_suffix) {
							error_exit("ERROR: float suffix on int");
						}
						
						if (is_third_int) {
							if (is_fourth_dot) {
								if (is_fifth_float_suffix) {
									var type_bit_count : Int = get_bit_from_type(result_3);
									var new_float : MhFloat = new MhFloat(result + "." + result_2, type_bit_count, result_3);
									new_tokens.push(FloatT(new_float));
									position += 4;
								}
								else {
									error_exit("ERROR: float should be typed, missing suffix");
								}
							}
							else {
								error_exit("ERROR: any number should be typed, missing suffix (float)");
							}
						}
						else if (is_third_int_suffix) {
							var type_bit_count : Int = get_bit_from_type(result_2);
							var new_int : MhInt = new MhInt(result, type_bit_count, result_2);
							new_tokens.push(IntT(new_int));
							position += 2;
						}
						else if (is_third_uint_suffix) {
							var type_bit_count : Int = get_bit_from_type(result_2);
							var new_uint : MhUInt = new MhUInt(result, type_bit_count, result_2);
							new_tokens.push(UIntT(new_uint));
							position += 2;
						}
						else {
							error_exit("ERROR: unclosed int, missing suffix");
						}
					}
					else {
						error_exit("ERROR: any number should be typed, missing suffix (int)");
					}
				}
				else {
					new_tokens.push(current_token);
				}
			}
			else {
				new_tokens.push(current_token);
			}
			
			position += 1;
			if (position >= max_l) {
				cont = false;
			}
		}
		
		return new_tokens;
	}
	
	
	public static inline function extract_type_from_token(in_token : Token) : String {
		switch (in_token) {
			case IntT(obj):
				return obj.raw_type_name;
			case UIntT(obj):
				return obj.raw_type_name;
			case FloatT(obj):
				return obj.raw_type_name;
			case IHexT(obj):
				return obj.raw_type_name;
			case UHexT(obj):
				return obj.raw_type_name;
			case FHexT(obj):
				return obj.raw_type_name;
			case FunctionCallT(obj):
				return obj.raw_type_name;
			case ExprParentesisT(obj):
				return obj.raw_type_name;
			default: return null;
		}
	}
	
	public static inline function extract_type_from_token_static(in_token : Token) : String {
		switch (in_token) {
			case IntT(obj):
				return obj.raw_type_name;
			case UIntT(obj):
				return obj.raw_type_name;
			case FloatT(obj):
				return obj.raw_type_name;
			case IHexT(obj):
				return obj.raw_type_name;
			case UHexT(obj):
				return obj.raw_type_name;
			case FHexT(obj):
				return obj.raw_type_name;
			case ExprParentesisT(obj):
				return obj.raw_type_name;
			default: return null;
		}
	}
	
	public static inline function extract_type_from_token_static_oneword(in_token : Token) : String {
		switch (in_token) {
			case IntT(obj):
				return obj.raw_type_name;
			case UIntT(obj):
				return obj.raw_type_name;
			case FloatT(obj):
				return obj.raw_type_name;
			case IHexT(obj):
				return obj.raw_type_name;
			case UHexT(obj):
				return obj.raw_type_name;
			case FHexT(obj):
				return obj.raw_type_name;
			default: return null;
		}
	}
	
	public static inline function word_to_str(wrd : Token) : String {
		var result : String = '';
		if (wrd.match(Word(_))) {
			result = switch (wrd) {
    			case Word(st): st;
    			default: null;
			};
		}
		
		return result;
	}
}

class MhFunctionCall {
	public var parent : MhScope;
	public var prototype : MhFunc;
	public var raw_name : String;
	public var raw_type_name : String;
	public var call_expr : Array<TokenContainer> = [];
	
	public function new(ce : Array<TokenContainer>, prnt : MhScope = null) {
		this.call_expr = ce;
		this.parent = prnt;
	}
	
	public function call_check() {
		
	}
	
}

class MhExprParentesis {
	public var parent : MhScope;
	public var raw_type_name : String;
	public var tokens : Array<Token>;
	
	public function new(mtokens : Array<Token>, prnt : MhScope = null) {
		this.tokens = mtokens;
		this.parent = prnt;
	}
	
	public function typecheck() {
		
	}
}

class TokenContainer {
	public var tokens : Array<Token> = [];
	public var raw_type_name : String;
	
	public function new(mtokens : Array<Token>) {
		this.tokens = mtokens;
		//trace('token container');
		//trace(tokens);
	}
	
	public function typecheck() {
		
	}
}

class MhInt {
	public var value : String;
	public var bit_count : Int;
	public var raw_type_name : String;
	
	
	public function new(val : String, bc : Int, rtn : String) {
		this.value = val;
		this.bit_count = bc;
		this.raw_type_name = rtn;
	}
}

class MhUInt {
	public var value : String;
	public var bit_count : Int;
	public var raw_type_name : String;
	
	
	public function new(val : String, bc : Int, rtn : String) {
		this.value = val;
		this.bit_count = bc;
		this.raw_type_name = rtn;
	}
}

class MhFloat {
	public var value : String;
	public var bit_count : Int;
	public var raw_type_name : String;
	
	
	public function new(val : String, bc : Int, rtn : String) {
		this.value = val;
		this.bit_count = bc;
		this.raw_type_name = rtn;
	}
}

class MhiHex {
	public var value : String;
	public var bit_count : Int;
	public var raw_type_name : String;
	
	
	public function new(val : String, bc : Int, rtn : String) {
		this.value = val;
		this.bit_count = bc;
		this.raw_type_name = rtn;
	}
}

class MhuHex {
	public var value : String;
	public var bit_count : Int;
	public var raw_type_name : String;
	
	
	public function new(val : String, bc : Int, rtn : String) {
		this.value = val;
		this.bit_count = bc;
		this.raw_type_name = rtn;
	}
}


class MhfHex {
	public var value : String;
	public var bit_count : Int;
	public var raw_type_name : String;
	
	
	public function new(val : String, bc : Int, rtn : String) {
		this.value = val;
		this.bit_count = bc;
		this.raw_type_name = rtn;
	}
}

class MhImport {
	public var parent : MhScope;
	public var path : Array<Token> = [];
	public var raw_name : String = "";
	
	public function new(pt : Array<Token>, nm : String, prnt : MhScope = null) {
		this.path = pt;
		this.raw_name = nm;
		this.parent = prnt;
		//trace('import:');
		//trace(pt);
	}
}

class MhReturn {
	public var parent : MhScope;
	public var tokens : Array<Token> = [];
	public var raw_type_name : String = "";
	
	public function new(ttk : Array<Token>, prnt : MhScope = null) {
		this.tokens = ttk;
		this.parent = prnt;
		//trace('return:');
		//trace(ttk);
	}
	
	public function typecheck() {
		
	}
}

class MhExpression {
	public var parent : MhScope;
	public var tokens : Array<Token> = [];
	public var raw_type_name : String = "";
	
	public function new(mtokens : Array<Token>, prnt : MhScope = null) {
		this.tokens = mtokens;
		this.parent = prnt;
		trace('expr:');
		trace(tokens);
	}
	
	public function typecheck() {
		
	}
}

class MhAssignment {
	public var parent : MhScope;
	public var left : Array<Token> = [];
	public var right : Array<Token> = [];
	public var left_type : Token;
	public var right_type : Token;
	public var left_raw_type : String = "";
	public var right_raw_type : String = "";
	public var eq_mod : Token;
	
	public function new(lf : Array<Token>, rg : Array<Token>, em : Token = Nothing, prnt : MhScope = null) {
		this.left = lf;
		this.right = rg;
		this.eq_mod = em;
		this.parent = prnt;
		//trace('assig:');
		//trace('left:');
		//trace(left);
		//trace('right:');
		//trace(right);
		//trace('mod:');
		//trace(eq_mod);
	}
	
}

class MhVar {
	public var parent : MhScope;
	
	public var raw_name : String = "";
	public var raw_type_name : String = "";
	
	public var default_tokens : Array<Token> = [];
	
	public function new(nm : String, tp : String, def : Array<Token>, prnt : MhScope = null) {
		this.raw_name = nm;
		this.raw_type_name = tp;
		this.default_tokens = def;
		this.parent = prnt;
		//this.default_tokens = Main.parse_nums(this.default_tokens);
		//trace('var:');
		//trace(def);
	}
}

class MhConst {
	public var parent : MhScope;
	
	public var raw_name : String = "";
	public var raw_type_name : String = "";
	
	public var default_tokens : Array<Token> = [];
	
	public function new(nm : String, tp : String, def : Array<Token>, prnt : MhScope = null) {
		this.raw_name = nm;
		this.raw_type_name = tp;
		this.default_tokens = def;
		this.parent = prnt;
		//this.default_tokens = Main.parse_nums(this.default_tokens);
		//trace('const:');
		//trace(def);
	}
	
	public function generate_string() : String {
		var type_str : String = "";
		var name_str : String = "";
		
		var result : String = raw_name;
		
		var first_name_sym : String = result.charAt(0);
		
		if (!Main.sym_has_reg(first_name_sym)) {
			Main.error_exit('ERROR: only (letter, not a digit or symbol) allowed in first const name charater');
		}
		
		name_str = const_prefix + result;
		
		var result_1 : String = raw_type_name;
		
		type_str = Main.generate_type(result_1);
		
		
		return '';
	}
}

class MhFunc {
	public var parent : MhScope;
	
	public var raw_name : String = "";
	public var raw_type_name : String = "";
	
	public var args : Array<MhFuncArg>;
	
	public var string_cache : String = "";
	public var is_cache_inited : Bool = false;
	
	public function new(nm : String, tp : String, arg : Array<MhFuncArg>, prnt : MhScope = null) {
		this.raw_name = nm;
		this.raw_type_name = tp;
		this.args = arg;
		this.parent = prnt;
		//trace('func:');
		//trace(arg);
	} 
	
	public function generate_func_string() : String {
		if (is_cache_inited) {
			return this.string_cache;
		}
		else {
			this.string_cache = generate_string_raw();
			this.is_cache_inited = true;
			return this.string_cache;
		}
	}
	
	public function generate_string_raw() : String {
		var func_str : String = "";
		
		var type_str : String = "";
		var name_str : String = "";
		
		var result : String = this.raw_name;
		
		var first_name_sym : String = result.charAt(0);
		
		if (!Main.sym_has_reg(first_name_sym)) {
			Main.error_exit('ERROR: only (letter, not a digit or symbol) allowed in first func name charater');
		}
		
		name_str = func_prefix + result;
		
		var result_1 : String = this.raw_type_name;
			
		type_str = Main.generate_type(result_1);
		
		var func_args_str : String = "";
		var arg_l = args.length;
		
		if (arg_l == 0) {
			func_args_str = "void";
		}
		else {
			for (i in 0...arg_l) {
				func_args_str += args[i].generate_string();
				if (i < (arg_l - 1)) {
					func_args_str += ", ";
				}
			}
		}
		
		func_str = type_str + " " + name_str + "(" + func_args_str + ")";
		
		return func_str;
	}
	
}

class MhFuncArg {
	public var raw_name : String = "";
	public var raw_type_name : String = "";
	public var default_val : Token;
	
	public function new(nm : String, tp : String, def_val : Token = Nothing) {
		this.raw_name = nm;
		this.raw_type_name = tp;
		this.default_val = def_val;
		
		if (def_val != Nothing) {
			this.typecheck();
		}
	}
	
	public function typecheck() {
		var etype : String = Main.extract_type_from_token_static_oneword(this.default_val);
		
		if (etype == null) {
			Main.error_exit('ERROR: function args support only static constants as default : ' + raw_name);
		}
		
		if (etype != raw_type_name) {
			Main.error_exit('ERROR: incompatible constant type as default val ; ' + raw_name + " : " + raw_type_name + " = " + etype);
		}
	}
	
	public function generate_string() : String {
		var name_str : String = "";
		var type_str : String = "";
		
		var result : String = raw_name;
		
		var first_name_sym : String = result.charAt(0);
		
		if (!Main.sym_has_reg(first_name_sym)) {
			Main.error_exit('ERROR: only (letter, not a digit or symbol) allowed in first func arg name charater');
		}
		
		name_str = var_prefix + result;
		
		var result_1 : String = raw_type_name;
		
		type_str = Main.generate_type(result_1);
		
		var end_str : String = type_str + " " + name_str;
		
		return end_str;
	}
}

class MhStruct {}

class MhClass {}

class MhIf {
	public var parent : MhScope;
	public var statement : Array<Token>;
	
	public function new(stt : Array<Token>, prnt : MhScope = null) {
		this.statement = stt;
		this.parent = prnt;
		//trace('if:');
		//trace(stt);
	}
	
}

class MhFor {
	public var parent : MhScope;
	public var raw_vari_token : String;
	public var statement : Array<TokenContainer>;
	
	public function new(vari : String, stt : Array<TokenContainer>, prnt = null) {
		this.raw_vari_token = vari;
		this.statement = stt;
		this.parent = prnt;
		//trace('for:');
		//trace(stt);
	}
	
}

class MhWhile {
	public var parent : MhScope;
	public var statement : Array<Token>;
	
	public function new(stt : Array<Token>, prnt : MhScope = null) {
		this.statement = stt;
		this.parent = prnt;
		//trace('while:');
		//trace(stt);
	}
}


class MhScope {
	public var parent : MhScope;
	public var scope_type : ScopeType;
	
	public var tokens : Array<Token> = [];
	
	public var local_scope_funcs : Array<MhFunc> = [];
	public var local_scope_vars : Array<MhVar> = [];
	public var local_scope_const : Array<MhConst> = [];
	
	public function new(mtokens : Array<Token>, stype : ScopeType, prnt : MhScope = null) {
		this.tokens = mtokens;
		this.scope_type = stype;
		this.parent = prnt;
	}
	
	public function pack_scopes() {
		if (tokens.length > 0) {
			// parse scopes
			// parse if
			var newtokens : Array<Token> = Main.global_tree_parse(tokens, IfKw, BlockScope, this);
			newtokens = Main.global_tree_parse(newtokens, ElifKw, BlockScope, this);
			newtokens = Main.global_tree_parse(newtokens, ElseKw, BlockScope, this);
			
			// parse loops
			newtokens = Main.global_tree_parse(newtokens, ForKw, LoopScope, this);
			newtokens = Main.global_tree_parse(newtokens, WhileKw, LoopScope, this);
			
			
			// parse declarations
			newtokens = Main.ifs_parse(newtokens, this);
			newtokens = Main.whiles_parse(newtokens, this);
			newtokens = Main.fors_parse(newtokens, this);
			newtokens = Main.vars_parse(newtokens, this);
			newtokens = Main.consts_parse(newtokens, this);
			newtokens = Main.returns_parse(newtokens, this);
			newtokens = Main.expressions_parse(newtokens, this);
			
			//trace(' ');
			//trace(newtokens);
			
			// store
			tokens = newtokens;
		}
	}
	
	public function find_funcs() {
		for (i in tokens) {
			if (i.match(FuncT(_))) {
				
				var result : MhFunc = switch (i) {
    				case FuncT(lf): lf;
    				default: null;
				};
				
				add_func_to_visibility(result);
			}
		}
	}
	
	public function find_vars() {
		for (i in tokens) {
			if (i.match(VarT(_))) {
				
				var result : MhVar = switch (i) {
    				case VarT(lv): lv;
    				default: null;
				};
				
				add_var_to_visibility(result);
			}
		}
	}
	
	public function find_consts() {
		for (i in tokens) {
			if (i.match(ConstT(_))) {
				
				var result : MhConst = switch (i) {
    				case ConstT(lc): lc;
    				default: null;
				};
				
				add_const_to_visibility(result);
			}
		}
	}
	
	public function add_func_to_visibility(fa : MhFunc) {
		var is_scope_valid : Bool = (scope_type == GlobalScope) || (scope_type == StructScope);
		if (is_scope_valid) {
			var fa_name : String = fa.raw_name;
			var is_in_scope : MhFunc = scope_has_word_func(fa_name);
			var is_reserved : Bool = reserved_function_names.contains(fa_name);
			
			if (is_reserved) {
				Main.error_exit("ERROR: try to redefine reserved function names : " + fa_name);
			}
			
			if (is_in_scope == null) {
				local_scope_funcs.push(fa);
			}
			else {
				Main.error_exit("ERROR: function redefinition : " + fa_name);
			}
		}
		else {
			Main.error_exit("ERROR: functions can be defined only in : GlobalScope, StructScope");
		}
	}
	
	public function add_var_to_visibility(va : MhVar) {
		var va_name : String = va.raw_name;
		var is_in_tree : MhVar = tree_has_word_var(va_name);
		
		if (is_in_tree == null) {
			local_scope_vars.push(va);
		}
		else {
			Main.error_exit("ERROR: variable redefinition : " + va_name);
		}
	}
	
	public function add_const_to_visibility(ca : MhConst) {
		var ca_name : String = ca.raw_name;
		var is_in_tree : MhConst = tree_has_word_const(ca_name);
		
		if (is_in_tree == null) {
			local_scope_const.push(ca);
		}
		else {
			Main.error_exit("ERROR: constant redefinition : " + ca_name);
		}
	}
	
	public function trace_scope_visibilitys() {
		trace('FUNCS : ');
		for (i in local_scope_funcs) {
			trace(i.raw_name, i.raw_type_name, i.args);
		}
		
		trace('');
		trace('VARS : ');
		
		for (i in local_scope_vars) {
			trace(i.raw_name, i.raw_type_name, i.default_tokens);
		}
		
		trace('');
		trace('CONSTS : ');
		
		for (i in local_scope_const) {
			trace(i.raw_name, i.raw_type_name, i.default_tokens);
		}
	}
	
	public function generate_forward_func_definition() : String {
		var end_text : StringBuf = new StringBuf();
		
		for (i in local_scope_funcs) {
			var func_str : String = i.generate_func_string() + ";\n";
			end_text.add(func_str);
		}
		
		return end_text.toString();
	}
	
	public function generate_consts_string() : String {
		return '';
	}
	
	public function get_scope_return() : Int {return 0;}
	
	public function tree_has_word_var(nm_word : String) : MhVar {
		var cont : Bool = true;
		
		var current_scope : MhScope = this;
		while (cont) {
			var found_var : MhVar = current_scope.scope_has_word_var(nm_word);
			
			if (found_var != null) {
				return found_var;
			}
			
			current_scope = current_scope.parent;
			
			if (current_scope == null) {
				return null;
			}
		}
		
		return null;
	}
	
	// return type if has, null if not
	public function scope_has_word_var(nm_word : String) : MhVar {
		for (i in local_scope_vars) {
			if (i.raw_name == nm_word) {
				return i;
			}
		}
		
		return null;
	}
	
	public function tree_has_word_const(nm_word : String) : MhConst {
		var cont : Bool = true;
		
		var current_scope : MhScope = this;
		while (cont) {
			var found_const : MhConst = current_scope.scope_has_word_const(nm_word);
			
			if (found_const != null) {
				return found_const;
			}
			
			current_scope = current_scope.parent;
			
			if (current_scope == null) {
				return null;
			}
		}
		
		return null;
	}
	
	public function scope_has_word_const(nm_word : String) : MhConst {
		for (i in local_scope_const) {
			if (i.raw_name == nm_word) {
				return i;
			}
		}
		
		return null;
	}
	
	public function tree_has_word_func(nm_word : String) : MhFunc {
		var cont : Bool = true;
		
		var current_scope : MhScope = this;
		while (cont) {
			var found_func : MhFunc = current_scope.scope_has_word_func(nm_word);
			
			if (found_func != null) {
				return found_func;
			}
			
			current_scope = current_scope.parent;
			
			if (current_scope == null) {
				return null;
			}
		}
		
		return null;
	}
	
	public function scope_has_word_func(nm_word : String) : MhFunc {
		for (i in local_scope_funcs) {
			if (i.raw_name == nm_word) {
				return i;
			}
		}
		
		return null;
	}
}

