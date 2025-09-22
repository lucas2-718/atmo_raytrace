use std::collections::HashMap;
use std::io::Write;
use std::sync::LazyLock;
use regex::{Match, Regex, RegexBuilder};
use gpp::{process_str,Context};
use itertools::{intersperse, Itertools};

static GENERICS_MATCH: LazyLock<Regex> = LazyLock::new(||{RegexBuilder::new("#generic (.*?) by (.*?) as (.*?)\\r?\\n\\r?(.*?)#endgen").dot_matches_new_line(true).build().unwrap()});
static INCLUDE_MATCH: LazyLock<Regex> = LazyLock::new(||{Regex::new("#include (.*?)\r\n").unwrap()});


#[derive(Debug)]
struct Instantiator {
    name: String,
    namecarr: Vec<char>,
    args: Vec<String>,
}

impl Instantiator {
    fn new(s: &str) -> Instantiator {
        let mut layer = 0;
        let mut namecarr = Vec::new();
        let mut args = Vec::new();
        let mut carg = String::new();
        for c in s.chars() {
            match (layer, c) {
                (_, '<') => layer += 1,
                (1, '>') => break,
                (_, '>') => layer -= 1,
                (0, c) => namecarr.push(c),
                (_, ',') => {
                    args.push(carg);
                    carg = String::new()
                },
                (_, c) => carg.push(c),
            }
        }
        if carg.len() > 0 { args.push(carg) }
        Self { name: namecarr.iter().collect(), namecarr, args }
    }
    fn capture(&self, s: &str) -> Vec<(String,Vec<String>)> {
        let mut idx = 0;

        let mut layer = 0;
        let mut captures = Vec::new();
        let mut args = Vec::new();
        let mut carg = String::new();
        let mut name = String::new();
        for c in s.chars() {
            name.push(c);
            if (idx>=self.namecarr.len()) {
                match (layer, c) {
                    (0, '<') => layer += 1,
                    (_, '<') => {carg.push('<'); layer += 1;},
                    (1, '>') => {
                        layer = 0;
                        idx = 0;
                        if carg.len() > 0 { args.push(carg); carg = String::new() }
                        captures.push((name,args));
                        name = String::new();
                        args = Vec::new();
                    },
                    (_, '>') => {carg.push('>'); layer -= 1;},
                    (1, ',') => {
                        args.push(carg);
                        carg = String::new()
                    },
                    (0, c) => {
                        idx = 0;
                        layer = 0;
                    }
                    (_, c) => carg.push(c),
                }
            }
            else {
                if (c == self.namecarr[idx]) {
                    idx += 1;
                } else {
                    idx = 0;
                    name = String::new();
                }
            }
        }
        captures
    }
}

#[derive(Debug)]
struct Generic {
    args: Vec<String>,
    instantiator: Instantiator,
    replacement: String,
    code: String,
    instantiations: HashMap<Vec<String>,u64>,
    index: u64,
}

impl Generic {
    fn instantiate(&mut self, params: &Vec<String>) -> (String,Option<String>) {
        if self.instantiations.get(&params[..])!=None {
            let name = self.replacement.replace("##",&format!("{}",self.instantiations[&params[..]]));
            (name, None)
        }
        else {
            let name = self.replacement.replace("##",&format!("{}",self.index));
            self.instantiations.insert(params.clone(),self.index);
            let mut code = self.code.clone();
            for i in 0..params.len() {
                code = code.replace(&self.args[i],&params[i]);
            }
            code = code.replace("##",&format!("{}",self.index));
            self.index+=1;
            (name,Some(code))
        }
    }
    fn find_instantiate(&mut self, mut code: String) -> (String,Vec<String>) {
        let mut out_codes: Vec<String> = Vec::new();
        for (name,params) in self.instantiator.capture(&code) {//self.instantiator.captures_iter(&code).map(|i|{(i[0].to_string(),i.iter().map(|s|{s.unwrap().as_str().to_string()}).collect::<Vec<String>>())}).collect::<Vec<(String,Vec<String>)>>() {
            let (renaming,new_code) : (String,Option<String>) = self.instantiate(&params);
            code = code.replace(&name,&renaming);
            if let Some(new_code) = new_code {out_codes.push(new_code);}
        }
        (code,out_codes)
    }
}

#[derive(Debug)]
pub struct GenericsCode {
    generics: Vec<Generic>,
    code: String,
}

pub fn load_file(path: &str) -> String {
    match std::fs::read_to_string(path) {
        Ok(v) => v,
        Err(e1) => match std::fs::read_to_string(format!("C:/Users/Home/RustroverProjects/untitled1/src/{}",path)) {
            Ok(v) => v,
            Err(e2) => match std::fs::read_to_string(format!("C:/Users/Home/RustroverProjects/untitled1/src{}",path)) {
                Ok(v) => v,
                Err(e3) => format!("Error: Unable to find file {}!",path)
            }
        }
    }
}

pub fn handle_includes(code: String) -> String {
    let mut ncode = code.clone();
    for include in INCLUDE_MATCH.captures_iter(code.as_str()) {
        let (full, [file]) = include.extract();
        ncode = ncode.replace(&full,&handle_includes(load_file(file)))
    }
    ncode
}

impl GenericsCode {
    pub fn from_path(path: &str) -> GenericsCode {
        Self::new(load_file(path))
    }
    pub fn new(code: String) -> Self {
        let code = handle_includes(code);
        let mut generics = Vec::new();
        for generic in GENERICS_MATCH.captures_iter(code.as_str()) { //extract all generics from the code with a regex
            let (_, [args, instantiator, replacement, code]) = generic.extract();
            let args = args.split(",").map(|s| { s.to_string() }).collect(); //split the arguments into a list
            /*let mut instantiator = instantiator.to_string();
            for args in &args {
                instantiator = instantiator.replace(args, "(.*?)") //replace all args in the instantiator with regex matches so it can be used as a regex
            }
            let instantiator = Regex::new(instantiator.as_str()).unwrap(); //convert to a regex */
            let replacement = replacement.to_string();
            let code = code.to_string();
            generics.push(Generic { //create a generic with all of its components
                args,
                instantiator: Instantiator::new(instantiator),//instantiator,
                replacement,
                code,
                instantiations: HashMap::new(),
                index: 0,
            })
        }
        Self {
            generics, code: GENERICS_MATCH.replace_all(code.as_str(),"").to_string() //remove all generics from the code to be instantiated later
        }
    }
    fn full_remap(&mut self, code_whole: String) -> String {
        //recursively go through the code, split it by functions, and instantiate all generics within above their callsite
        let mut final_code = String::new();
        for mut code in split_by(&code_whole,&"fn") {
            let mut instances = Vec::new();
            for generic in &mut self.generics {
                let (code_, mut i_) = generic.find_instantiate(code);
                //find and instantiate all generics locally
                code = code_;
                instances.append(&mut i_);
                //add generic instantiations to a list to be added later
            }

            let mut prepend_code = String::new();
            for instance in instances {
                prepend_code.push_str(&self.full_remap(instance));
                //for each instantiation, recursively instantiate all generics
            }
            final_code.push_str(&prepend_code); //add before-code to final code
            final_code.push_str(&code); //add current code to final code
        }
        final_code
    }
    pub fn compile(&mut self) -> String {
        let debug_match = Regex::new("#debug (.*)\r").unwrap(); //configure debug output files by searching for #debug
        let debug_loc = match debug_match.captures_iter(&self.code).next() {
            Some(v) => Some(v.extract::<1>().1[0].to_string()),
            None => None,
        };
        self.code = debug_match.replace(&self.code,"").to_string(); //remove debug directives
        let mut output = String::new();
        for partial in split_by(&self.code,&"fn") {
            output.push_str(&self.full_remap(partial)); //instantiate all generics
        }
        let output = reorder_directives(&output);
        let mut context = Context::new(); //create gpp context
        let out = process_str(&output,&mut context).unwrap(); //process wgsl shader with gpp
        if let Some(debug_loc) = debug_loc { //output intermediate stages for debugging
            std::fs::File::create(format!("src\\debug\\output_{}",debug_loc)).unwrap().write_all(output.as_bytes()).unwrap();
            std::fs::File::create(format!("src\\debug\\final_{}",debug_loc)).unwrap().write_all(out.as_bytes()).unwrap();
        }
        out
    }
}

fn reorder_directives(code: &str) -> String {
    let mut directiveBin = Vec::new();
    let mut codeBin = Vec::new();
    for line in code.split("\n") {
        if (line.starts_with('#')) {directiveBin.push(line);}
        else {codeBin.push(line);}
    }
    directiveBin.into_iter().chain(codeBin.into_iter()).intersperse("\n").collect()
}

fn split_by(code: &str, pat: &str) -> Vec<String> {
    let mut functions = code.split(pat);
    let mut spl = vec![functions.next().unwrap().to_owned()];
    spl.extend(&mut functions.map(|s|{pat.to_string()+s}));
    spl
}