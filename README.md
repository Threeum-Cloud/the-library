<p align="center">
  <a href="https://mindyard.threeum.cloud/library/"><img src="assets/cover.png" alt="The Library, spelled on the spines of books on a shelf. 800+ open models and growing. Take one home, free." width="760"></a>
</p>

<p align="center">
  <strong>An archive of open AI models, old and new, that anyone can take home and keep.</strong>
</p>

<p align="center">
  <a href="https://mindyard.threeum.cloud/library/">Browse the shelves</a> ·
  <a href="CATALOG.md">Every model</a> ·
  <a href="#talk-to-one-now">Talk to one now</a> ·
  <a href="#add-a-model">Add a model</a>
</p>

## Our promise

AI should not be something that only a few companies can hold. The Library is our archive of open models that people should have access to, no matter what. We promise to help keep AI open, as much as we can, for as long as we can.

This repository is part of that promise. The list and the code are here for anyone to use, copy and carry on.

## Talk to one now

Paste this in a terminal, on a Mac with an Apple chip or on Linux:

```sh
curl -fsSL https://mindyard.threeum.cloud/run/gemma3-270m | bash
```

It downloads a small model (253 MB) and opens a chat with it, on your own computer. No account, no key, no bill.

<p align="center"><img src="assets/chat.svg" alt="A terminal. The line downloads Gemma 3 270M, says that everything stays on this computer, and answers a question." width="760"></p>

For another model, change the name at the end of the line. The names are on [each model's page](https://mindyard.threeum.cloud/library/).

- **Private.** The model runs on your computer. What you type stays there, and no network port is opened.
- **Easy to remove.** Everything is in `~/.mindyard`. Delete that folder and it is all gone.
- **Nothing hidden.** The line runs [run.sh](run.sh), with the model's name on top. Read it first if you like:

```sh
curl -fsSL https://mindyard.threeum.cloud/run/gemma3-270m | less
```

On Windows and on Macs with an Intel chip, you can download the models but the chat does not work yet.

## What is in here

| File | What it is |
| --- | --- |
| [library.json](library.json) | The list: 800+ models with maker, where they are made, license, sizes, warnings and where each file is |
| [CATALOG.md](CATALOG.md) | The same list, for reading |
| [run.sh](run.sh) | The script that downloads a model and opens the chat |
| [scripts/library.py](scripts/library.py) | Checks the list, and checks that every file is still there |
| [scripts/try_chat.py](scripts/try_chat.py) | Downloads a small model and talks to it, as a test |

The model files are not in this repository. They stay with their makers, and with the people who pack them into smaller sizes. The list says who, for every file.

## The archive

A library keeps the good and the bad. [The archive](CATALOG.md#the-archive) holds models that are old, uncensored, or have a problem you should know about:

- **Uncensored:** the limits that most models have were taken out.
- **Code that can be tricked:** a bad picture or document can make it run harmful commands on your computer.
- **Runs its maker's code:** it only works with a program from its maker.
- **Read the license first:** no business use, research only, extra rules, or not clear.
- **Old file types:** files of this age can hide code. We read the inside of each one before we list it.

Every model there has its warning in the list. New to AI? Start with a model outside the archive. We leave out anything malicious.

## Use the list in your own project

`library.json` is plain data. For example, these are the chat models that are a download of less than 2 GB:

```sh
jq -r '.models[] | .name as $n | .sizes[].versions[] | select(.chat and .bytes < 2e9) | "\($n)\t\(.id)"' library.json
```

Each version has a `repo` and its `files`. The address of a file is `https://huggingface.co/<repo>/resolve/main/<file>`.

| Word | Meaning |
| --- | --- |
| `lighter`, `standard`, `better`, `full` | The same model in different file sizes. A bigger file keeps more of the original quality and needs more memory |
| `chat` | The chat line works with this version |
| `made_in` | Where the maker has its main office: `USA`, `EU`, `UK`, `China` or `elsewhere`. Left out when we could not confirm it |
| `original` | The maker's own full set of files |
| `archive` | The model is in the archive, and on this shelf |
| `warnings` | What to watch for. Some models outside the archive have one too |

## Add a model

Is one missing, old or new? [Suggest it](https://github.com/Threeum-Cloud/the-library/issues/new/choose), or add it yourself: [CONTRIBUTING.md](CONTRIBUTING.md). We add accepted models to the website too.

## Licenses

The code and the list are under the [Apache License 2.0](LICENSE).

**Each model keeps the license its maker gave it.** Many allow any use. Some have limits, for example no commercial use. We copy the license name into the list to help you, but the maker's own page is what counts, so read it before you use a model for work.

## Thanks

To everyone who makes a model and lets the world have it. To [llama.cpp](https://github.com/ggml-org/llama.cpp), the engine behind the chat. And to ggml-org, Unsloth, bartowski, mradermacher and LM Studio Community, who pack models so that they fit on normal computers.

<a href="https://mindyard.threeum.cloud/library/"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/logo-on-dark.svg"><img src="assets/logo.svg" alt="The Library by MindYard" width="230"></picture></a>

The Library is made by [MindYard](https://mindyard.threeum.cloud), part of Threeum Cloud. We are not affiliated with the makers of the models.
