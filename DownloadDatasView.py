
import Types
from DownloadDataView import DownloadDataView

import tkinter as tk
from tkinter import ttk
from collections.abc import Iterable

class DownloadDatasView(ttk.Frame):

    downloadDataViews: dict[
        Types.DownloadData.Id,
        DownloadDataView
    ]
    selectedDownloadDataViews: dict[
        Types.DownloadData.Id,
        None
    ]
    downloadsContainer: ttk.Frame

    def __init__(
        self,
        master: tk.Misc
    ) -> None:
        super().__init__(
            master
        )
        self.downloadDataViews = {}
        self.selectedDownloadDataViews = {}
        self.downloadsContainer = ttk.Frame(
            master=self
        )
        self.downloadsContainer.pack(
            fill="both",
            expand=True
        )

    def getDownloadDataIds(
        self
    ) -> tuple[ Types.DownloadData.Id, ... ]:
        return tuple(self.downloadDataViews.keys())

    def getSelectedDownloadDataIds(
        self
    ) -> tuple[ Types.DownloadData.Id, ... ]:
        return tuple(self.selectedDownloadDataViews.keys())

    def addDownload(
        self,
        downloadData: Types.DownloadData
    ) -> DownloadDataView:

        def _onClickCallback(
            event,
            downloadDataId
        ) -> None:
            self.toggleDownloadDataViewSelection(downloadDataId)

        downloadDataView = DownloadDataView(
            master=self.downloadsContainer,
            downloadData=downloadData,
            onClickCallback=_onClickCallback
        )
        downloadDataView.pack(
            fill="x",
            padx=5,
            pady=3
        )
        self.downloadDataViews[downloadData.id] = downloadDataView
        return downloadDataView

    def toggleDownloadDataViewSelection(
        self,
        downloadDataId: Types.DownloadData.Id
    ) -> None:
        downloadDataView = self.downloadDataViews.get(downloadDataId)
        if downloadDataView is None:
            return
        if downloadDataId in self.selectedDownloadDataViews:
            del self.selectedDownloadDataViews[downloadDataId]
            downloadDataView.setSelected(False)
        else:
            self.selectedDownloadDataViews[downloadDataId] = None
            downloadDataView.setSelected(True)

    def updateDownload(
        self,
        downloadData: Types.DownloadData
    ) -> None:
        downloadDataView = self.downloadDataViews.get(
            downloadData.id
        )
        if downloadDataView is not None:
            downloadDataView.updateDownloadData(downloadData)

    def removeDownloadById(
        self,
        downloadId: Types.DownloadData.Id
    ) -> None:
        downloadDataView = self.downloadDataViews.pop(
            downloadId,
            None
        )
        if downloadDataView is not None:
            downloadDataView.destroy()
        self.selectedDownloadDataViews.pop(
            downloadId,
            None
        )

    def removeDownloadsByIds(
        self,
        downloadIds: Iterable[Types.DownloadData.Id]
    ) -> None:
        for downloadId in downloadIds:
            self.removeDownloadById(downloadId)

    def updateDownloads(
        self,
        downloadDatas: Types.DownloadDatas
    ) -> None:

        # Remove views for downloads that no longer exist.
        for downloadId in list(self.downloadDataViews.keys()):
            if downloadId not in downloadDatas:
                self.removeDownloadById(downloadId)

        # Add or update download views.
        for downloadId, downloadData in downloadDatas.items():
            downloadDataView = self.downloadDataViews.get(downloadId)
            if downloadDataView is None:
                self.addDownload(downloadData)
            else:
                downloadDataView.updateDownloadData(downloadData)

    def clearDownloads(self) -> None:
        for downloadDataView in self.downloadDataViews.values():
            downloadDataView.destroy()
        self.downloadDataViews.clear()
        self.selectedDownloadDataViews.clear()
