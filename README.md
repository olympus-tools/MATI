# MATI

This package provides a standalone interface for reading and writing MATLAB MAT-files. It supports reading version v7.3 (HDF5) via `h5py` and older versions (v7.0 and lower) via `scipy.io.loadmat`. The `get` method intelligently determines the MAT-file version and uses the appropriate backend for reading.
The default `write` function specifically targets v7.3 files. 
It is designed for easy usage with minimal dependencies.

## Installation

MATI is distributed as a source package. The recommended way to use MATI is within a Python virtual environment.

### Prerequisites

Before setting up MATI, ensure your system meets the following requirements:

*   **Operating System**: Linux, Windows
*   **Python**: Version equal to 3.13.7 or higher and lower than 3.15
*   **Build Tools**: `make` (only required for **Option A: Automated Setup**)
*   **uv**: `uv` package manager alternative to pip, further information see [here](https://docs.astral.sh/uv/)
*   **Repository**: Clone MATI:
    ```bash
    git clone https://github.com/olympus-tools/MATI.git mati
    cd mati
    ```

### Installation in Virtual Environment (Recommended)

Using a virtual environment is recommended to avoid conflicts with system packages. You can set this up automatically or manually.

Choose one of the following setup options from the repository root:

#### Option A: Via Makefile

```bash
make setup-venv
```

#### Option B: Via uv

```bash
uv sync --all-extras
```

#### Option C: Via Python

Create and activate a virtual environment:

```bash
# Create
python -m venv .venv

# Activate on Linux/macOS
source .venv/bin/activate

# Activate in Windows PowerShell
.\.venv\Scripts\Activate.ps1

# Activate in Windows Command Prompt
.\.venv\Scripts\activate.bat
```

Then install MATI and its development dependencies:

```bash
python -m pip install -e ".[dev]"
```

## Usage

The command depends on how you set up the environment. If you used the Makefile or
`uv`, run Python with `uv run` (for example, `uv run python your_script.py`). If you
created and activated the virtual environment manually, run `python` directly.

To use this interface, you can import the `MatInterface` class and call its static methods.

```python
from pathlib import Path
from mati.mati import MatInterface
import numpy as np

# Example: Writing a MAT file
signals_to_write = [
    {
        "label": "signal1",
        "timestamps": np.array([0.0, 1.0, 2.0]),
        "value": np.array([10, 20, 30]),
    },
    {
        "label": "signal2",
        "timestamps": np.array([0.0, 1.0, 2.0]),
        "value": np.array([[1, 2], [3, 4], [5, 6]]),
    },
]
output_file = Path("output.mat")
MatInterface.write(output_path=output_file, signals=signals_to_write)

# Example: Reading a MAT file
signals_read = MatInterface.get(file_path=output_file)
print(signals_read)

# Example: Reading specific signals from a struct
signals_from_struct = MatInterface.get(file_path=output_file, struct_list=["my_struct"])

# Example: Reading signals with a label filter
signal_1_data = MatInterface.get(file_path=output_file, label_filter=["signal1"])
```

## Supported Data Layouts

The `MatInterface` supports two primary layouts when reading MAT files.

### 1. Timeseries Struct Layout (Default for `write`)
Each signal is encapsulated in its own group containing its specific time vector and data.

```text
/ (root or struct_group)
├── signal_1/
│   ├── Time  (dataset: 1-D timestamps)
│   ├── Data  (dataset: N-D values)
│   └── Events (group: empty, necessary metadata for MATLAB)
└── signal_2/
    ├── Time  (dataset: 1-D timestamps)
    ├── Data  (dataset: N-D values)
    └── Events (group: empty, necessary metadata for MATLAB)
```

### 2. Flat Signal Arrays
Signals are stored as datasets at the same level, sharing a common timestamp vector.

```text
/ (root or struct_group)
├── signal_1    (dataset: N-D values)
├── signal_2    (dataset: N-D values)
└── timestamps  (dataset: 1-D shared timestamps, must be named 'timestamps')
```

### 3. Nested Struct Layout (via `struct_list`)
The interface can target signals nested within MATLAB structs (HDF5 groups). Within a single targeted struct, all signals must follow the **same** layout; combining layouts within one struct is not supported.

#### Layout: Struct with Flat Signals
All datasets within the struct share a common timestamp vector.

```text
/ (root)
└── my_struct_A/   <-- Targeted via struct_list=['my_struct_A']
    ├── signal_1   (dataset: N-D values)
    ├── signal_2   (dataset: N-D values)
    └── timestamps (dataset: 1-D shared timestamps)
```

#### Layout: Struct with Timeseries Groups
Each signal within the struct is its own group containing its specific time vector.

```text
/ (root)
└── my_struct_B/   <-- Targeted via struct_list=['my_struct_B']
    ├── signal_1/
    │   ├── Time
    │   └── Data
    └── signal_2/
        ├── Time
        └── Data
```

## API Documentation

```python 
MatInterface.write(output_path: Path, signals: list[dict[str, str | np.typing.NDArray[np.generic]]], format: Literal["v7.3", "v7"] = "v7.3") -> None
```

*   **Description:** Writes a list of signals to a MAT 7.3 file (HDF5) or, with `format="v7"`, to a MAT 7.0 file via `scipy.io.savemat`. In a MAT 7.3 file, each signal is stored as a top-level HDF5 group containing 'Time', 'Data', and 'Events' members ('Events' can be ignored, just for MATLAB compatibility). 
Additional the group carries `MATLAB_class = "timeseries"` and `MATLAB_fields` attributes for MATLAB compatibility.
*   **Arguments:**
    *   `output_path` (Path): The path to the output MAT file.
    *   `signals` (list[dict]): A list of dictionaries, where each dictionary represents a signal and must contain:
        *   `'label'` (str): The name of the signal.
        *   `'timestamps'` (np.ndarray): A 1-D NumPy array of timestamps (float).
        *   `'value'` (np.ndarray): A 1-D, 2-D, or 3-D NumPy array representing the signal's values. The dtype will be mapped to a corresponding MATLAB numerical type.
    *   `format` (Literal["v7.3", "v7"], optional): The MAT-file version to write. Defaults to `"v7.3"`.
*   **Note:** This method adds MATLAB-specific headers and attributes for compatibility. MATLAB's `load()` will recognize the structure, but true MATLAB `timeseries` objects require MATLAB's MCOS serialization, which cannot be produced from Python.

```python
MatInterface.get(file_path: Path, label_filter: list[str] | None = None, struct_list: list[str] | None = None) -> list[dict[str, str | np.typing.NDArray[np.generic]]]
```

*   **Description:** Reads signals from a MAT 7.3 or lower file. It intelligently determines the MAT-file version and uses either `h5py` for v7.3 (HDF5) files or `scipy.io.loadmat` for older versions. It supports 2 different data layouts:
    *   **Timeseries struct layout:** Each signal is a group containing 'Time' and 'Data' sub-datasets.
    *   **Flat signal arrays:** Signals are top-level datasets, with timestamps assumed to be in a separate dataset named 'timestamps'.
    It can optionally filter signals by `label_filter` or by reading from specific `struct_list` groups within the MAT file.
*   **Arguments:**
    *   `file_path` (Path): The path to the MAT file to read.
    *   `label_filter` (list[str] | None, optional): A list of signal names (labels) to filter and read. If `None`, all readable signals are returned.
    *   `struct_list` (list[str] | None, optional): A list of struct group names within the MAT file from which to extract signals. If `None`, signals are read from the root level of the MAT file.
*   **Returns:** A list of dictionaries, where each dictionary represents a signal and contains:
    *   `'label'` (str): The name of the signal.
    *   `'timestamps'` (np.ndarray | None): A 1-D NumPy array of timestamps, or `None` if not found.
    *   `'value'` (np.ndarray): A NumPy array containing the signal's values.
*   **Note:** This method does not support MATLAB MCOS `timeseries` objects due to their opaque serialization. It also skips internal HDF5 groups like `#refs#` and `#subsystem#`.

## Get in touch with us

- [Support Request](https://github.com/olympus-tools/MATI/issues/new?template=support_request.md)
- [Bug Report](https://github.com/olympus-tools/MATI/issues/new?template=bug_report.md)
- [Feature Request](https://github.com/olympus-tools/MATI/issues/new?template=feature_request.md)

## Contribution to the MATI project

We are committed to a welcoming and inclusive community. To contribute to the MATI project, please see the [CONTRIBUTING.md](https://github.com/olympus-tools/MATI/blob/master/CONTRIBUTING.md) file for details.

## License

This project is licensed under the Apache License 2.0 — see the [LICENSE](https://github.com/olympus-tools/MATI/blob/master/LICENSE) file for details.

### Third-Party Dependencies

This project includes or depends on third-party software components. The licenses of all runtime dependencies are listed in `THIRD_PARTY_LICENSES.txt`, which is part of every release archive.

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
