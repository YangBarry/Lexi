import AppKit

/// The menu bar glyph (the app's "L" mark), embedded as a base64 PNG so the
/// binary stays self-contained when copied between Macs. Rendered as a template
/// image, so macOS tints it to match the menu bar in light or dark mode.
enum MenuIcon {
    static let image: NSImage = {
        let data = Data(base64Encoded: base64) ?? Data()
        let img = NSImage(data: data) ?? NSImage()
        img.size = NSSize(width: 18, height: 18)
        img.isTemplate = true
        return img
    }()

    private static let base64 =
    "iVBORw0KGgoAAAANSUhEUgAAACwAAAAsCAYAAAAehFoBAAACW0lEQVR4nO2ZPWsVQRSGnxk3kCgSsJCQgOIHIqIgko9CBCvBMohgZ2EviiJRUVSE/IZ0IT8g" +
    "RSrBJggiMWU6wV5SWFj4ebMrB87Acrm7c2ezO8kueWFZ2FlmnnnnzMzOWWiZjKfsUEBdGbBTA1O3ZAqeiVsngDvA0ZKRyPT6A3wG3gMWSJsCTgY8szq0l4FF" +
    "YFVDQ8D6OyX3f8AcMLNXwE7S8CfgNn49Bq4SQYmnfFTfKXJNynrAuGcCRwPOFKhsmHtNhkC/BKRIIY7l43vPgLMAkCjh0EmH6arDKZFkuxbDhn0mS8tka6rH" +
    "tC2Go8l2aR02AdAHIdH0Tte6GI4mS8tkaZls21aJxFM+zMSTE/XvnAH9J+wqSovq8AH7JIB/gXNaV6o5isaUlJT5XBpR2IfALeAKcBa4oAfTfO5ikFx5f5vS" +
    "4S1ge9A7VYFHNIHySJMt4vBxYB344gHNKw9ktKMXgfvAkoaXPCuVSwDOAxsDJqfAip6owyc16yMN32X3WgMeFBkaOumcswvAG+AMMKF5NYFd0Q5XOTIl6mYp" +
    "U8ikc7BPgdcFsO6dKsqGWV2G/ZZwIM8U9nTNsLXtdC6pLTP3OfBKYScbgM1ybVYOCaOp1xd6OdiNBp3NqgKLsz90nX0JnIoA61UZ8HfgGjCtE0wy8h+Bewo7" +
    "prC73S3zBnm/X8oaOwL8BM4DU7o+3gTeafkv6lVP79JmELCLoW/AdeCS/gr4CswCN4bZfSouAD0d1Q9FL/n2eankLXBYh+xYw7+2dtThZWAz9H+J2Y8f+CZg" +
    "MsRUGjMj2qj+A6xXiemMUCNaAAAAAElFTkSuQmCC"
}
