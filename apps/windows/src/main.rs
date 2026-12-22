// Offline file-reference probe until the native Windows UI can be built and tested.
use droplater::Shelf;
use std::path::PathBuf;
use std::process::ExitCode;

fn main() -> ExitCode {
    let mut shelf = Shelf::default();
    shelf.append(std::env::args_os().skip(1).map(PathBuf::from));
    match shelf.snapshot() {
        Ok(files) if files.is_empty() => {
            eprintln!("Usage: droplater <file> [file ...]");
            ExitCode::from(2)
        }
        Ok(files) => {
            println!("{} files", files.len());
            for file in files {
                println!("{}", file.display());
            }
            ExitCode::SUCCESS
        }
        Err(path) => {
            eprintln!("Unavailable: {}", path.display());
            ExitCode::FAILURE
        }
    }
}
