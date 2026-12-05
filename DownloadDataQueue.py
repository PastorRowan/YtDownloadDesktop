
import Types
from Paths import Paths

import threading
import time
import os
import copy
from collections.abc import Iterable

class DownloadDataQueue:

    def __init__(self) -> None:
        self._downloadDatas: Types.DownloadDatas = {}
        self._lock: threading.RLock = threading.RLock()
        self._condition = threading.Condition(self._lock)
        self._currentDownloadId: Types.DownloadData.Id | None = None
        self._worker: threading.Thread = threading.Thread(
            target=self._downloadWorker,
            daemon=True
        )
        self._worker.start()

    """
    WARNING: method does not acquire dequeue lock, locking must be done by the calling function
    """
    def _getDownloadDataById(
        self,
        downloadId: Types.DownloadData.Id
    ) -> Types.DownloadData | None:
        return self._downloadDatas.get(downloadId)

    def getDownloadDataById(
        self,
        downloadId: Types.DownloadData.Id
    ) -> Types.DownloadData | None:
        with self._lock:
            return copy.deepcopy(self._getDownloadDataById(downloadId))

    def _getDownloadDatas(self) -> Types.DownloadDatas:
        return self._downloadDatas

    def getDownloadDatas(self) -> Types.DownloadDatas:
        with self._lock:
            return copy.deepcopy(self._getDownloadDatas())

    def _addDownloadData(
        self,
        downloadData: Types.DownloadData
    ) -> bool:
        if downloadData.id in self._downloadDatas:
            return False
        self._downloadDatas[downloadData.id] = downloadData
        self._condition.notify()
        return True

    def addDownloadData(
        self,
        downloadData: Types.DownloadData
    ) -> bool:
        try:
            with self._lock:
                return self._addDownloadData(downloadData)
        except Exception as e:
            print(f"Failed to add download '{downloadData}' to DownloadQueue: ", e)
            return False

    def _doesDownloadDataExist(
        self,
        downloadDataId: Types.DownloadData.Id
    ) -> bool:
        downloadData = self._getDownloadDataById(downloadDataId)
        return downloadData is not None

    def doesDownloadDataExist(
        self,
        downloadDataId: Types.DownloadData.Id
    ) -> bool:
        try:
            with self._lock:
                return self._doesDownloadDataExist(downloadDataId)
        except Exception as e:
            print(f"Failed to check if download data with id '{downloadDataId}' exists in download data queue: ", e)
            return False

    def _removeDownloadDataById(
        self,
        downloadId: Types.DownloadData.Id
    ) -> bool:
        downloadData = self._downloadDatas.pop(downloadId, None)
        return downloadData is not None

    def removeDownloadDataById(
        self,
        downloadId: Types.DownloadData.Id
    ) -> bool:
        try:
            with self._lock:
                return self._removeDownloadDataById(downloadId)
        except Exception as e:
            print("Failed to remove download from DownloadQueue: ", e)
            return False

    def _removeDownloadDatasById(
        self,
        downloadIds: Iterable[Types.DownloadData.Id]
    ) -> None:
        for downloadId in downloadIds:
            self._removeDownloadDataById(downloadId)

    def removeDownloadDatasById(
        self,
        downloadIds: Iterable[Types.DownloadData.Id]
    ) -> None:
        try:
            with self._lock:
                self._removeDownloadDatasById(downloadIds)
        except Exception as e:
            print(f"Failed to remove downloads with ids '{downloadIds}' from DownloadQueue: ", e)

    def _downloadWorker(self) -> None:
        UPDATE_INTERVAL: float = 1.5
        while True:

            with self._condition:
                while not self._downloadDatas:
                    self._condition.wait()

            downloadData: Types.DownloadData | None = None
            downloadDataId: Types.DownloadData.Id = -1

            yt_dlp = None

            try:

                import yt_dlp

                with self._lock:
                    downloadData = next(iter(self._downloadDatas.values()), None)
                    if downloadData is not None:
                        downloadDataId = downloadData.id
                        downloadCancelEvent = threading.Event()
                        self._currentDownloadId = downloadDataId
                        self._currentDownloadCancelEvent = downloadCancelEvent
                    else:
                        raise Exception("downloadData is None because queue is empty")

                if (
                    downloadData is None
                ) or (
                    downloadDataId <= -1
                ) or (
                    (
                        not downloadData.isVideoDownload and
                        not downloadData.isAudioDownload and
                        not downloadData.isSubtitleDownload
                    )
                ):
                    print(f"Error: failed to get the 1st download or no download media was selected")
                    continue

                if downloadData.url == None:
                    raise Exception(f"Error: download with id '{downloadData.id}' has no url, removing download from DownloadQueue")

                last_update_time: float = 0.0
                def progressHook(data):
                    nonlocal downloadDataId
                    nonlocal last_update_time

                    now: float = time.time()

                    # throttle downloadData updates
                    if now - last_update_time < UPDATE_INTERVAL:
                        return

                    last_update_time = now

                    # Check whether the download still exists.
                    doesDownloadDataExist = self.doesDownloadDataExist(downloadDataId)

                    if not doesDownloadDataExist:
                        print(f"Download with id '{downloadDataId}' was removed. Cancelling download...")
                        raise yt_dlp.utils.DownloadError(f"Download '{downloadDataId}' was cancelled")

                    downloadedBytes: Types.DownloadData.DownloadedBytes = data.get("downloaded_bytes")
                    totalBytes: Types.DownloadData.TotalBytes = data.get("total_bytes") or data.get("total_bytes_estimate")

                    progress: Types.DownloadData.Progress = 0
                    if downloadedBytes is not None and totalBytes is not None:
                        progress = downloadedBytes / totalBytes

                    infoDict: Types.InfoDict = data.get("info_dict", {})

                    title: Types.DownloadData.Title = infoDict.get("title")

                    if self._lock.acquire(blocking=False):
                        try:
                            downloadData: Types.DownloadData | None = self._getDownloadDataById(downloadDataId)
                            if downloadData is None:
                                raise Exception(f"Failed to get download data with id '{downloadDataId}' during update")
                            if downloadedBytes is not None:
                                downloadData.downloadedBytes = downloadedBytes
                            if totalBytes is not None:
                                downloadData.totalBytes = totalBytes
                            downloadData.progress = progress
                            if title is not None:
                                downloadData.title = title
                        except Exception as e:
                            print(f"Error: failed to update download data with id '{downloadDataId}': ", e)
                        finally:
                            self._lock.release()

                downloadOptions = {
                    "ffmpeg_location": str(Paths.ffmpeg()),
                    "js_runtimes": {
                        "quickjs": {
                            "path": str(Paths.qjs())
                        }
                    },
                    "remote_components": ["ejs:github"],
                    "progress_hooks": [progressHook],
                    "cachedir": str(Paths.yt_dlp_cache_dir()),
                    "no_color": True,
                    "retries": 10,
                    "fragment_retries": 10,
                    "concurrent_fragments": 16,

                    "skip_download": (
                        not downloadData.isVideoDownload and
                        not downloadData.isAudioDownload
                    ),
                    "writesubtitles": downloadData.isSubtitleDownload,
                    "writeautomaticsub": downloadData.isSubtitleDownload,
                    "subtitleslangs": (
                        ["all"] if downloadData.isSubtitleDownload else None
                    ),
                    "subtitlesformat": (
                        "best" if downloadData.isSubtitleDownload else None
                    ),

                    "merge_output_format": (
                        downloadData.mediaContainerFormat.value if downloadData.isVideoDownload and downloadData.isAudioDownload else None
                    ),
                    "remuxvideo": (
                        downloadData.mediaContainerFormat.value
                        if downloadData.isVideoDownload
                        else None
                    ),
                    "postprocessor_args": {
                        "ffmpeg": [
                            "-threads",
                            str(os.cpu_count() or 1)
                        ]
                    },

                }

                """
                maybe need it
                    "postprocessors": (
                        [{
                            "key": "FFmpegExtractAudio",
                            "preferredcodec": downloadData.audioData.audioCodec
                        }]
                        if downloadData.isAudioDownload and not downloadData.isVideoDownload
                        else None
                    )
                """

                videoFormat: str = (
                    f"bv*"
                    f"[height<={downloadData.videoData.maximumVideoHeight}]"
                    f"[vcodec^={downloadData.videoData.videoCodec.value}]"
                )

                audioFormat: str = (
                    f"ba*"
                    f"[abr<={downloadData.audioData.maximumAudioBitRate}]"
                    f"[acodec^={downloadData.audioData.audioCodec.value}]"
                )

                formatString: str | None = (
                    f"{videoFormat}+{audioFormat}"
                    if downloadData.isVideoDownload and downloadData.isAudioDownload
                    else videoFormat
                    if downloadData.isVideoDownload
                    else audioFormat
                    if downloadData.isAudioDownload
                    else None
                )

                downloadOptions["format"] = formatString

                # Remove options that are not applicable.
                downloadOptions = {
                    key: value
                    for key, value in downloadOptions.items()
                    if value is not None
                }

                with yt_dlp.YoutubeDL(downloadOptions) as ydl_download: 

                    infoDict = ydl_download.extract_info(
                        url=downloadData.url,
                        download=True
                    )

            except Exception as e:
                print("Failed to download media or download was cancelled: ", e)

            finally:
                if downloadData is not None:
                    with self._lock:
                        if self._currentDownloadId == downloadData.id:
                            self._currentDownloadId = None
                    self.removeDownloadDataById(downloadData.id)
