# Help The Library grow

The easiest way: [suggest a model](https://github.com/Threeum-Cloud/the-library/issues/new/choose). You only need a link.

## Which models belong here

- Anyone can download the files without asking for permission or signing in.
- The maker's license lets people use the model. Name that license exactly as the maker does.
- The files come from the maker, or from ggml-org, unsloth, bartowski, mradermacher or lmstudio-community.
- The files are GGUF, or safetensors for the maker's full set. Older file types can run code when they are opened, so we read what is inside first, and the model gets a warning.

A model that is uncensored, has a known problem or has an unclear license can go in the archive. Give it an `archive` shelf and at least one entry in `warnings`, in words that a beginner understands.

We never list anything malicious: hidden code, leaked or stolen models, or models made to hurt people.

Old models are welcome. So are small ones, and models for languages that are often left out.

## Add it yourself

1. Add the model to `library.json`, in order of `id`. Copy a similar model as a start.
2. Make the page again, and check your work. You need only Python 3.9 or newer.

   ```sh
   python3 scripts/library.py catalog
   python3 scripts/library.py check
   ```

3. Open a pull request with a link to the maker's page and to the license.

## Change the script

`run.sh` runs on other people's computers, so we keep it short and careful: it never asks for a password, never changes the system and never opens a network port. It must work with bash 3.2, which is on every Mac. Test it with:

```sh
python3 scripts/try_chat.py
```

Found a security problem? Please report it [privately](https://github.com/Threeum-Cloud/the-library/security/advisories/new).
