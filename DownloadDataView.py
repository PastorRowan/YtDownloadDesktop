
import Types

import tkinter as tk
from tkinter import ttk
from collections.abc import Callable

class DownloadDataView(ttk.Frame):

    type TitleLabel = ttk.Label
    type ProgressBar = ttk.Progressbar
    type OnClick = Callable[ [ tk.Event, Types.DownloadData.Id ], None ] | None

    _downloadId: Types.DownloadData.Id
    _titleLabel: TitleLabel
    _progressBar: ProgressBar
    _onClickCallback: OnClick
    _selected: bool

    def __init__(
        self,
        master: tk.Misc,
        downloadData: Types.DownloadData,
        onClickCallback: OnClick = None
    ) -> None:
        super().__init__(
            master
        )

        self._downloadId = downloadData.id
        self._onClickCallback = onClickCallback
        self._selected = False

        self._titleLabel = ttk.Label(
            master=self,
            anchor="w"
        )
        self._titleLabel.pack(fill="x")
        self._titleLabel.bind(
            sequence="<Button-1>",
            func=self._onClick
        )

        self._progressBar = ttk.Progressbar(
            master=self,
            orient="horizontal",
            mode="determinate",
            maximum=100,
            value=0,
            style="Download.Horizontal.TProgressbar"
        )
        self._progressBar.pack(fill="x")
        self._progressBar.bind(
            sequence="<Button-1>",
            func=self._onClick
        )

        self.bind(
            sequence="<Button-1>",
            func=self._onClick
        )

        style = ttk.Style(
            master=self
        )

        style.configure(
            "DownloadDataView.TFrame",
            background="#FFFFFF"
        )

        style.configure(
            "DownloadDataView.Selected.TFrame",
            background="#514F4F"
        )

        style.configure(
            style="DownloadDataView.Title.TLabel",
            background="#FFFFFF",
            # foreground="#707070"
        )
        style.configure(
            style="DownloadDataView.Selected.Title.TLabel",
            background="#8B8B8B",
        )

        style.configure(
            style="DownloadDataView.Progress.Horizontal.TProgressbar",
            background="#FFFFFF",
            # foreground="#707070"
        )
        style.configure(
            style="DownloadDataView.Selected.Progress.Horizontal.TProgressbar",
            background="#8B8B8B",
        )

        self.updateDownloadData(downloadData)
        self.setSelected(False)

    def setSelected(
        self,
        selected: bool
    ) -> None:
        self._selected = selected
        self.configure(
                style=(
                    "DownloadDataView.Selected.TFrame"
                    if selected
                    else "DownloadDataView.TFrame"
                )
            )
        self._titleLabel.configure(
                style=(
                    "DownloadDataView.Selected.Title.TLabel"
                    if selected
                    else "DownloadDataView.Title.TLabel"
                )
            )
        self._progressBar.configure(
                style=(
                    "DownloadDataView.Selected.Progress.Horizontal.TProgressbar"
                    if selected
                    else "DownloadDataView.Progress.Horizontal.TProgressbar"
                )
            )

    def _onClick(
        self,
        event: tk.Event
    ) -> None:
        print("_onClick")
        if self._onClickCallback is not None:
            self._onClickCallback(
                event,
                self._downloadId
            )

    def updateDownloadData(
        self,
        downloadData: Types.DownloadData
    ) -> None:

        title = downloadData.title or "Preparing download..."
        progress = downloadData.progress * 100

        if title != self._titleLabel.cget("text"):
            self._titleLabel.configure(
                text=title
            )

        if progress != self._progressBar.cget("value"):
            self._progressBar.configure(
                value=progress
            )
