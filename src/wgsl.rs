use std::collections::HashMap;
use std::io::Write;
use std::sync::LazyLock;
use regex::{Match, Regex, RegexBuilder};
use gpp::{process_str,Context};

static GENERICS_MATCH: LazyLock<Regex> = LazyLock::new(||{RegexBuilder::new("#generic (.*?) by (.*?) as (.*?)\\r?\\n\\r?(.*?)#endgen").dot_matches_new_line(true).build().unwrap()});
static SPECIALIZATION_MATCH: LazyLock<Regex> = LazyLock::new(||{Regex::new("#specialize (.*?) with\\n(.*?)#endspec").unwrap()});


#[derive(Debug)]
struct Generic {
    args: Vec<String>,
    instantiator: Regex,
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
            for i in 0..params.len()-1 {
                code = code.replace(&self.args[i],&params[i+1]);
            }
            code = code.replace("##",&format!("{}",self.index));
            self.index+=1;
            (name,Some(code))
        }
    }
    fn find_instantiate(&mut self, mut code: String) -> (String,Vec<String>) {
        let mut out_codes: Vec<String> = Vec::new();
        for (name,params) in self.instantiator.captures_iter(&code).map(|i|{(i[0].to_string(),i.iter().map(|s|{s.unwrap().as_str().to_string()}).collect::<Vec<String>>())}).collect::<Vec<(String,Vec<String>)>>() {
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

impl GenericsCode {
    pub fn new(code: String) -> Self {
        let mut generics = Vec::new();
        for generic in GENERICS_MATCH.captures_iter(code.as_str()) {
            let (_, [args, instantiator, replacement, code]) = generic.extract();
            let args = args.split(",").map(|s| { s.to_string() }).collect();
            let mut instantiator = instantiator.to_string();
            for args in &args {
                instantiator = instantiator.replace(args, "(.*?)")
            }
            let instantiator = Regex::new(instantiator.as_str()).unwrap();
            let replacement = replacement.to_string();
            let code = code.to_string();
            generics.push(Generic {
                args,
                instantiator,
                replacement,
                code,
                instantiations: HashMap::new(),
                index: 0,
            })
        }
        Self {
            generics, code: GENERICS_MATCH.replace_all(code.as_str(),"").to_string()
        }
    }
    fn full_remap(&mut self, code_whole: String) -> String {
        let mut final_code = String::new();
        for mut code in split_by_fn(&code_whole) {
            let mut instances = Vec::new();
            for generic in &mut self.generics {
                let (code_, mut i_) = generic.find_instantiate(code);
                code = code_;
                instances.append(&mut i_);
            }

            let mut prepend_code = String::new();
            for instance in instances {
                prepend_code.push_str(&self.full_remap(instance));
            }
            final_code.push_str(&prepend_code);
            final_code.push_str(&code);
        }
        final_code
    }
    pub fn compile(&mut self) -> String {
        let debug_match = Regex::new("#debug (.*)\r").unwrap();
        let debug_loc = match debug_match.captures_iter(&self.code).next() {
            Some(v) => Some(v.extract::<1>().1[0].to_string()),
            None => None,
        };
        self.code = debug_match.replace(&self.code,"").to_string();
        let mut output = String::new();
        for partial in split_by_fn(&self.code) {
            output.push_str(&self.full_remap(partial));
        }
        let mut context = Context::new();
        let out = process_str(&output,&mut context).unwrap();
        if let Some(debug_loc) = debug_loc {
            std::fs::File::create(format!("src\\debug\\output_{}",debug_loc)).unwrap().write_all(output.as_bytes()).unwrap();
            std::fs::File::create(format!("src\\debug\\final_{}",debug_loc)).unwrap().write_all(out.as_bytes()).unwrap();
        }
        out
    }
}

fn split_by_fn(code: &str) -> Vec<String> {
    let mut functions = code.split("fn");
    let mut spl = vec![functions.next().unwrap().to_owned()];
    spl.extend(&mut functions.map(|s|{"fn".to_string()+s}));
    spl
}