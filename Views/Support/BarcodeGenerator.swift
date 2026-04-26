
import UIKit
import CoreImage.CIFilterBuiltins
enum BarcodeGenerator {
    static func makeCode128(from value: String) -> UIImage? {
        let trimmed = value.trimmedCardInput()

        guard CardInputValidator.isValidCode128Input(trimmed) else {
            return nil
        }

        let data = Data(trimmed.utf8)
        let filter = CIFilter.code128BarcodeGenerator()
        filter.message = data

        guard let outputImage = filter.outputImage else {
            return nil
        }

        let scaledImage = outputImage.transformed(by: CGAffineTransform(scaleX: 3, y: 3))
        let context = CIContext()

        guard let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) else {
            return nil
        }

        return UIImage(cgImage: cgImage)
    }
}
