import Foundation

enum ID3Tagger {
    static func embedMetadata(into fileURL: URL, track: SCTrack, session: URLSession) async {
        guard var audioData = try? Data(contentsOf: fileURL), !audioData.isEmpty else { return }

        var artworkData: Data?
        var mimeType = "image/jpeg"
        if let artURL = track.highResArtworkURL,
           let (data, response) = try? await session.data(from: artURL),
           !data.isEmpty {
            artworkData = data
            if let httpMime = (response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Type")?.lowercased(),
               httpMime.contains("png") {
                mimeType = "image/png"
            } else if data.starts(with: [0x89, 0x50, 0x4E, 0x47]) {
                mimeType = "image/png"
            }
        }

        // Strip existing ID3v2 header if present so we don't stack duplicate tags
        if audioData.count >= 10,
           audioData[0] == 0x49, audioData[1] == 0x44, audioData[2] == 0x33 { // "ID3"
            let s0 = Int(audioData[6] & 0x7F) << 21
            let s1 = Int(audioData[7] & 0x7F) << 14
            let s2 = Int(audioData[8] & 0x7F) << 7
            let s3 = Int(audioData[9] & 0x7F)
            let tagSize = 10 + s0 + s1 + s2 + s3
            if tagSize < audioData.count {
                audioData.removeFirst(tagSize)
            }
        }

        var frames = Data()
        frames.append(textFrame(id: "TIT2", text: track.title))
        frames.append(textFrame(id: "TPE1", text: track.user.username))
        if let artworkData {
            frames.append(apicFrame(imageData: artworkData, mimeType: mimeType))
        }

        var tag = Data([0x49, 0x44, 0x33, 0x03, 0x00, 0x00]) // ID3v2.3.0
        tag.append(syncsafeSize(frames.count))
        tag.append(frames)
        tag.append(audioData)

        try? tag.write(to: fileURL, options: .atomic)
    }

    private static func textFrame(id: String, text: String) -> Data {
        var payload = Data([0x01]) // UTF-16 with BOM
        if let utf16 = text.data(using: .utf16) {
            payload.append(utf16)
        }
        return frame(id: id, payload: payload)
    }

    private static func apicFrame(imageData: Data, mimeType: String) -> Data {
        var payload = Data([0x00]) // ISO-8859-1 for MIME & description
        if let mimeData = mimeType.data(using: .ascii) {
            payload.append(mimeData)
        }
        payload.append(0x00) // MIME null terminator
        payload.append(0x03) // Picture type: Cover (front)
        payload.append(0x00) // Empty description null terminator
        payload.append(imageData)
        return frame(id: "APIC", payload: payload)
    }

    private static func frame(id: String, payload: Data) -> Data {
        var data = Data()
        if let idBytes = id.data(using: .ascii) {
            data.append(idBytes.prefix(4))
        }
        var size = UInt32(payload.count).bigEndian
        data.append(Data(bytes: &size, count: 4))
        data.append(contentsOf: [0x00, 0x00]) // flags
        data.append(payload)
        return data
    }

    private static func syncsafeSize(_ size: Int) -> Data {
        let b0 = UInt8((size >> 21) & 0x7F)
        let b1 = UInt8((size >> 14) & 0x7F)
        let b2 = UInt8((size >> 7) & 0x7F)
        let b3 = UInt8(size & 0x7F)
        return Data([b0, b1, b2, b3])
    }
}
