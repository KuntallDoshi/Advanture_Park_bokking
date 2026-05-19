import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:http/http.dart' as http;
import 'package:printing/printing.dart';
import '../core/api_constants.dart';

class PdfService {
  // =========================================================
  // 1A. RECEIPT GENERATOR (Returns Bytes ONLY - For Server Upload)
  // =========================================================
  static Future<Uint8List> generateReceiptBytes(
      Map<String, dynamic> booking) async {
    final pdf = pw.Document();

    final fontRegular = await PdfGoogleFonts.robotoRegular();
    final fontBold = await PdfGoogleFonts.robotoBold();

    final contact = booking['contactDetails'] ?? {};
    final activities = booking['activities'] as List<dynamic>? ?? [];
    final date = booking['date'] ?? "N/A";
    final bookingRef = booking['bookingRef'] ?? "N/A";

    final paxCount = booking['paxCount'] ?? 1;
    final mobileNo = contact['mobileNo'] ?? "N/A";
    final fullName = contact['fullName'] ?? "N/A";

    double grandTotal =
        double.tryParse(booking['totalAmount'].toString()) ?? 0.0;
    double totalBaseAmount = grandTotal / 1.18;
    double totalGst = grandTotal - totalBaseAmount;
    double cgst = totalGst / 2;
    double sgst = totalGst / 2;

    pdf.addPage(pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(10),
        theme: pw.ThemeData.withFont(base: fontRegular, bold: fontBold),
        build: (context) => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Center(
                      child: pw.Text("DEVKA ADVENTURE ZONE",
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 14))),
                  pw.Center(
                      child: pw.Text("H A Corporation Pvt Ltd",
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 10))),
                  pw.SizedBox(height: 3),
                  pw.Center(
                      child: pw.Text("GSTIN: 26AADCH0842H1ZU",
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 8))),
                  pw.Center(
                      child: pw.Text("Address: Devka Garden, Nani Daman",
                          textAlign: pw.TextAlign.center,
                          style: const pw.TextStyle(fontSize: 8))),
                  pw.SizedBox(height: 6),
                  pw.Center(
                      child: pw.Text("Payment Receipt",
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 10,
                              decoration: pw.TextDecoration.underline))),
                  pw.Divider(thickness: 1),
                  pw.Text("Date: $date",
                      style: const pw.TextStyle(fontSize: 9)),
                  pw.Text("Ref No: #$bookingRef",
                      style: const pw.TextStyle(fontSize: 9)),
                  pw.SizedBox(height: 4),
                  pw.Text("Name: $fullName",
                      style: const pw.TextStyle(fontSize: 9)),
                  pw.Text("Mobile: $mobileNo",
                      style: const pw.TextStyle(fontSize: 9)),
                  pw.Text("Total Pax: $paxCount",
                      style: const pw.TextStyle(fontSize: 9)),
                  pw.Divider(thickness: 1),
                  pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text("Activities (${activities.length})",
                            style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold, fontSize: 9)),
                        pw.Text("Base + GST",
                            style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold, fontSize: 9)),
                      ]),
                  pw.SizedBox(height: 5),
                  ...activities.map((act) {
                    double itemTotal =
                        double.tryParse(act['price'].toString()) ?? 0.0;
                    double itemBase = itemTotal / 1.18;
                    double itemGst = itemTotal - itemBase;
                    String baseStr = itemBase
                        .toStringAsFixed(2)
                        .replaceAll(RegExp(r'\.00$'), '');
                    String gstStr = itemGst
                        .toStringAsFixed(2)
                        .replaceAll(RegExp(r'\.00$'), '');
                    return pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 3),
                      child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Expanded(
                                child: pw.Text("- ${act['name']}",
                                    style: const pw.TextStyle(fontSize: 9))),
                            pw.Text("₹$baseStr + $gstStr (GST)",
                                style: const pw.TextStyle(fontSize: 9)),
                          ]),
                    );
                  }).toList(),
                  pw.Divider(thickness: 1),
                  pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text("Total Base Amount:",
                            style: const pw.TextStyle(fontSize: 9)),
                        pw.Text("₹${totalBaseAmount.toStringAsFixed(2)}",
                            style: const pw.TextStyle(fontSize: 9)),
                      ]),
                  pw.SizedBox(height: 2),
                  pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text("Total CGST (9%):",
                            style: const pw.TextStyle(fontSize: 9)),
                        pw.Text("₹${cgst.toStringAsFixed(2)}",
                            style: const pw.TextStyle(fontSize: 9)),
                      ]),
                  pw.SizedBox(height: 2),
                  pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text("Total SGST (9%):",
                            style: const pw.TextStyle(fontSize: 9)),
                        pw.Text("₹${sgst.toStringAsFixed(2)}",
                            style: const pw.TextStyle(fontSize: 9)),
                      ]),
                  pw.Divider(borderStyle: pw.BorderStyle.dashed),
                  pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text("GRAND TOTAL PAID:",
                            style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold, fontSize: 11)),
                        pw.Text("₹${grandTotal.toStringAsFixed(2)}",
                            style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold, fontSize: 11)),
                      ]),
                  pw.SizedBox(height: 15),
                  pw.Center(
                      child: pw.Text("Thank you for visiting!",
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 9))),
                ])));

    return await pdf.save();
  }

  // =========================================================
  // 1B. RECEIPT DOWNLOADER (For the "RECEIPT" Button)
  // =========================================================
  static Future<void> generateReceiptPdf(Map<String, dynamic> booking) async {
    final bytes = await generateReceiptBytes(booking);
    final bookingRef = booking['bookingRef'] ?? "N/A";
    await Printing.sharePdf(bytes: bytes, filename: 'Receipt_$bookingRef.pdf');
  }

  // =========================================================
  // 2A. WAIVER GENERATOR (Returns Bytes ONLY - For Server Upload)
  // =========================================================
  static Future<Uint8List> generateWaiverPdfBytes(
      Map<String, dynamic> booking) async {
    final pdf = pw.Document();

    final contact = booking['contactDetails'] ?? {};
    final visitors = booking['visitors'] as List<dynamic>? ?? [];
    final bookingDate = booking['date'] ?? "N/A";

    final String serverUrl = ApiConstants.baseUrl.endsWith('/api')
        ? ApiConstants.baseUrl.substring(0, ApiConstants.baseUrl.length - 4)
        : ApiConstants.baseUrl;

    for (var visitor in visitors) {
      Uint8List? signatureBytes;
      if (visitor['sign'] != null && visitor['sign'].toString().isNotEmpty) {
        try {
          String signPath = visitor['sign'].toString().replaceAll(r'\', '/');
          if (signPath.startsWith('/')) signPath = signPath.substring(1);
          String fullUrl =
              signPath.startsWith('http') ? signPath : "$serverUrl/$signPath";
          final response = await http.get(Uri.parse(fullUrl));
          if (response.statusCode == 200) signatureBytes = response.bodyBytes;
        } catch (e) {
          print("Signature fetch error: $e");
        }
      }

      Uint8List? photoBytes;
      if (visitor['photo'] != null && visitor['photo'].toString().isNotEmpty) {
        try {
          String photoPath = visitor['photo'].toString().replaceAll(r'\', '/');
          if (photoPath.startsWith('/')) photoPath = photoPath.substring(1);
          String fullUrl = photoPath.startsWith('http')
              ? photoPath
              : "$serverUrl/$photoPath";
          final response = await http.get(Uri.parse(fullUrl));
          if (response.statusCode == 200) photoBytes = response.bodyBytes;
        } catch (e) {
          print("Photo fetch error: $e");
        }
      }

      bool isMinor = visitor['isMinor'] ?? false;
      String declarantName =
          isMinor ? (contact['fullName'] ?? "") : (visitor['name'] ?? "");

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 35),
          build: (pw.Context context) {
            return [
              pw.Center(
                  child: pw.Text(
                      "INDEMNITY, WAIVER AND ASSUMPTION OF RISK BOND",
                      style: pw.TextStyle(
                          fontSize: 12, fontWeight: pw.FontWeight.bold))),
              pw.SizedBox(height: 2),
              pw.Center(
                  child: pw.Text(
                      "(COMPLETE ALL SECTIONS IN BLOCK LETTERS USING YOUR OWN HANDWRITING)",
                      style: const pw.TextStyle(fontSize: 8))),
              pw.SizedBox(height: 15),

              // PARTICIPANT TABLE
              pw.Table.fromTextArray(
                border: pw.TableBorder.all(width: 0.5),
                headerStyle:
                    pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
                cellStyle: const pw.TextStyle(fontSize: 8),
                cellAlignment: pw.Alignment.center,
                headers: [
                  'NAME',
                  'GENDER',
                  'DOB',
                  'WEIGHT',
                  'BLOOD',
                  'NATION',
                  'MOBILE'
                ],
                data: [
                  [
                    visitor['name']?.toString().toUpperCase() ?? "",
                    visitor['gender']?.toString().toUpperCase() ?? "",
                    visitor['dob'] ?? "",
                    visitor['weight']?.toString() ?? "",
                    visitor['bloodGroup']?.toString().toUpperCase() ?? "",
                    visitor['nationality']?.toString().toUpperCase() ?? "",
                    visitor['mobileNo'] ?? ""
                  ]
                ],
              ),
              pw.SizedBox(height: 8),

              // EMERGENCY CONTACT TABLE

              pw.Table.fromTextArray(
                border: pw.TableBorder.all(width: 0.5),
                headerStyle:
                    pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
                cellStyle: const pw.TextStyle(fontSize: 8),
                cellAlignment: pw.Alignment.center,
                headers: ['EMERGENCY CONTACT', 'RELATION', 'MOBILE', 'EMAIL'],
                data: [
                  [
                    contact['fullName']?.toString().toUpperCase() ?? "",
                    // 🟢 FIXED: Now it reads the specific relation for this visitor
                    (visitor['relation'] ?? "SELF").toString().toUpperCase(),
                    contact['mobileNo'] ?? "",
                    contact['email'] ?? ""
                  ]
                ],
              ),
              pw.SizedBox(height: 15),

              pw.Text(
                  "I acknowledge and understand that participation in Adventure Activities, including Zipline, Roller Coaster Zipline, Rope Courses, Rock Climbing, and Zip Cycle (hereinafter referred to as the \"Adventure Activities\"), involves inherent and substantial risks which may result in personal injury, bodily injury, permanent disability, death, or damage to property.",
                  textAlign: pw.TextAlign.justify,
                  style: const pw.TextStyle(fontSize: 8.5)),
              pw.SizedBox(height: 5),
              pw.Text(
                  "In consideration of being permitted to participate in the Adventure Activities organized by H A Corporation Private Limited (hereinafter referred to as the \"Released Party\"), I, ${declarantName.toUpperCase()}, acting voluntarily for me/my ward and of my own free will, for myself and on behalf of my heirs, legal representatives, executors, administrators, successors, spouse, next of kin, and assigns, hereby agree as follows:",
                  textAlign: pw.TextAlign.justify,
                  style: const pw.TextStyle(fontSize: 8.5)),
              pw.SizedBox(height: 10),

              pw.Text("A. MEDICAL FITNESS AND SAFETY COMPLIANCE",
                  style: pw.TextStyle(
                      fontSize: 9, fontWeight: pw.FontWeight.bold)),
              pw.Text(
                  "I confirm that I am physically and mentally fit, not under the influence of alcohol or drugs, have no medical condition or recent surgery (last 6 months) that increases risk, and have disclosed any regular medications.",
                  textAlign: pw.TextAlign.justify,
                  style: const pw.TextStyle(fontSize: 8.5)),
              pw.Text(
                  "I shall follow all safety instructions, use equipment as directed, and immediately inform staff if I feel unwell or unsafe.",
                  textAlign: pw.TextAlign.justify,
                  style: const pw.TextStyle(fontSize: 8.5)),
              pw.SizedBox(height: 8),

              pw.Text("B. RELEASE AND WAIVER",
                  style: pw.TextStyle(
                      fontSize: 9, fontWeight: pw.FontWeight.bold)),
              pw.Text(
                  "I hereby irrevocably release, waive, and discharge the following persons and entities (collectively referred to as the \"Released Parties\") from any and all claims, demands, actions, liabilities, losses, damages, or causes of action of any kind whatsoever, whether arising under contract, tort, negligence, strict liability, or otherwise, arising out of or in connection with my participation in the Adventure Activities:\n1. H A Corporation Private Limited (Devka Adventure Zone)\n2. Tourism Department, Daman\n3. Their Directors, Managers, Government Officers, and employees\n4. All instructors, operators, ground staff, support staff, and security personnel",
                  textAlign: pw.TextAlign.justify,
                  style: const pw.TextStyle(fontSize: 8.5)),
              pw.Text(
                  "This release includes claims relating to personal injury, bodily injury, death, and/or property damage, including those arising from the acts, omissions, or negligence of the Released Parties, to the extent permitted by law.",
                  textAlign: pw.TextAlign.justify,
                  style: const pw.TextStyle(fontSize: 8.5)),
              pw.SizedBox(height: 8),

              pw.Text("C. COVENANT NOT TO SUE",
                  style: pw.TextStyle(
                      fontSize: 9, fontWeight: pw.FontWeight.bold)),
              pw.Text(
                  "I agree that I shall not initiate, maintain, or assist any claim, complaint, or legal proceeding against any of the Released Parties for any injury, death, loss, or damage sustained by me as a result of participation in the Adventure Activities.",
                  textAlign: pw.TextAlign.justify,
                  style: const pw.TextStyle(fontSize: 8.5)),
              pw.Text(
                  "I further acknowledge that no insurance coverage is provided by the Released Parties for participants.",
                  textAlign: pw.TextAlign.justify,
                  style: const pw.TextStyle(fontSize: 8.5)),
              pw.SizedBox(height: 8),

              pw.Text("D. ASSUMPTION OF RISK",
                  style: pw.TextStyle(
                      fontSize: 9, fontWeight: pw.FontWeight.bold)),
              pw.Text(
                  "I voluntarily, knowingly, and expressly assume all known and unknown risks associated with the Adventure Activities, including risks arising from equipment, environmental conditions, human error, or the acts or omissions of the Released Parties.",
                  textAlign: pw.TextAlign.justify,
                  style: const pw.TextStyle(fontSize: 8.5)),
              pw.SizedBox(height: 8),

              pw.Text("E. GOVERNING LAW AND JURISDICTION",
                  style: pw.TextStyle(
                      fontSize: 9, fontWeight: pw.FontWeight.bold)),
              pw.Text(
                  "This Bond shall be governed by and construed in accordance with the laws of India, and the courts situated in the State of Gujarat shall have exclusive jurisdiction over all matters arising out of or in connection with this Bond.",
                  textAlign: pw.TextAlign.justify,
                  style: const pw.TextStyle(fontSize: 8.5)),
              pw.SizedBox(height: 8),

              pw.Text("F. ACKNOWLEDGEMENT",
                  style: pw.TextStyle(
                      fontSize: 9, fontWeight: pw.FontWeight.bold)),
              pw.Text(
                  "I confirm that I have carefully read and fully understood the contents of this Indemnity, Waiver and Assumption of Risk Bond, and I am signing the same voluntarily, with full knowledge of its legal effect and consequences.",
                  textAlign: pw.TextAlign.justify,
                  style: const pw.TextStyle(fontSize: 8.5)),

              pw.SizedBox(height: 20),
              pw.Divider(thickness: 0.5),
              pw.SizedBox(height: 5),

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text("Place: Daman",
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 9)),
                      pw.SizedBox(height: 5),
                      pw.Text("Date: $bookingDate",
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 9)),
                      pw.SizedBox(height: 15),
                      if (isMinor) ...[
                        pw.Text("Minor Name: ${visitor['name']}",
                            style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold, fontSize: 9)),
                        pw.SizedBox(height: 5),
                        pw.Text("Guardian Name: ${contact['fullName']}",
                            style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold, fontSize: 9)),
                      ] else ...[
                        pw.Text("Name: ${visitor['name']}",
                            style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold, fontSize: 9)),
                      ]
                    ],
                  ),
                  if (photoBytes != null)
                    pw.Container(
                      height: 75,
                      width: 75,
                      decoration: pw.BoxDecoration(
                          border: pw.Border.all(
                              color: PdfColors.black, width: 0.5)),
                      child: pw.Image(pw.MemoryImage(photoBytes),
                          fit: pw.BoxFit.cover),
                    )
                  else
                    pw.Container(
                      height: 75,
                      width: 75,
                      alignment: pw.Alignment.center,
                      decoration: pw.BoxDecoration(
                          border:
                              pw.Border.all(color: PdfColors.grey, width: 0.5)),
                      child: pw.Text("Photo\nMissing",
                          textAlign: pw.TextAlign.center,
                          style:
                              pw.TextStyle(color: PdfColors.grey, fontSize: 8)),
                    ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (signatureBytes != null)
                        pw.Container(
                          height: 40,
                          width: 140,
                          child: pw.Image(pw.MemoryImage(signatureBytes),
                              fit: pw.BoxFit.contain),
                        )
                      else
                        pw.SizedBox(height: 40, width: 140),
                      pw.Container(
                          width: 140, height: 1, color: PdfColors.black),
                      pw.SizedBox(height: 3),
                      pw.Text(isMinor ? "Guardian's Signature:" : "Signature:",
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 9)),
                    ],
                  )
                ],
              )
            ];
          },
        ),
      );
    }

    return await pdf.save();
  }

  // =========================================================
  // 3. BLANK WAIVER DOWNLOADER (Static Form)
  // =========================================================
  static Future<void> downloadBlankWaiverForm() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 35),
        build: (pw.Context context) {
          return [
            pw.Center(
                child: pw.Text("INDEMNITY, WAIVER AND ASSUMPTION OF RISK BOND",
                    style: pw.TextStyle(
                        fontSize: 12, fontWeight: pw.FontWeight.bold))),
            pw.SizedBox(height: 2),
            pw.Center(
                child: pw.Text(
                    "(COMPLETE ALL SECTIONS IN BLOCK LETTERS USING YOUR OWN HANDWRITING)",
                    style: const pw.TextStyle(fontSize: 8))),
            pw.SizedBox(height: 15),

            // BLANK PARTICIPANT TABLE
            pw.Table.fromTextArray(
              border: pw.TableBorder.all(width: 0.5),
              headerStyle:
                  pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellAlignment: pw.Alignment.center,
              headers: [
                'NAME',
                'GENDER',
                'DOB',
                'WEIGHT',
                'BLOOD',
                'NATION',
                'MOBILE'
              ],
              data: [
                ["\n\n", "", "", "", "", "", ""] // Empty row with some height
              ],
            ),
            pw.SizedBox(height: 8),

            // BLANK EMERGENCY CONTACT TABLE
            pw.Table.fromTextArray(
              border: pw.TableBorder.all(width: 0.5),
              headerStyle:
                  pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellAlignment: pw.Alignment.center,
              headers: ['EMERGENCY CONTACT', 'RELATION', 'MOBILE', 'EMAIL'],
              data: [
                ["\n\n", "", "", ""] // Empty row with some height
              ],
            ),
            pw.SizedBox(height: 15),

            // LEGAL TEXT
            pw.Text(
                "I acknowledge and understand that participation in Adventure Activities, including Zipline, Roller Coaster Zipline, Rope Courses, Rock Climbing, and Zip Cycle (hereinafter referred to as the \"Adventure Activities\"), involves inherent and substantial risks which may result in personal injury, bodily injury, permanent disability, death, or damage to property.",
                textAlign: pw.TextAlign.justify,
                style: const pw.TextStyle(fontSize: 8.5)),
            pw.SizedBox(height: 5),
            pw.Text(
                "In consideration of being permitted to participate in the Adventure Activities organized by HA Corporation Private Limited (hereinafter referred to as the \"Released Party\"), I, ____________________________________________________, acting voluntarily for me/my ward and of my own free will, for myself and on behalf of my heirs, legal representatives, executors, administrators, successors, spouse, next of kin, and assigns, hereby agree as follows:",
                textAlign: pw.TextAlign.justify,
                style: const pw.TextStyle(fontSize: 8.5)),
            pw.SizedBox(height: 10),

            pw.Text("A. MEDICAL FITNESS AND SAFETY COMPLIANCE",
                style:
                    pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
            pw.Text(
                "I confirm that I am physically and mentally fit, not under the influence of alcohol or drugs, have no medical condition or recent surgery (last 6 months) that increases risk, and have disclosed any regular medications.",
                textAlign: pw.TextAlign.justify,
                style: const pw.TextStyle(fontSize: 8.5)),
            pw.Text(
                "I shall follow all safety instructions, use equipment as directed, and immediately inform staff if I feel unwell or unsafe.",
                textAlign: pw.TextAlign.justify,
                style: const pw.TextStyle(fontSize: 8.5)),
            pw.SizedBox(height: 8),

            pw.Text("B. RELEASE AND WAIVER",
                style:
                    pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
            pw.Text(
                "I hereby irrevocably release, waive, and discharge the following persons and entities (collectively referred to as the \"Released Parties\") from any and all claims, demands, actions, liabilities, losses, damages, or causes of action of any kind whatsoever, whether arising under contract, tort, negligence, strict liability, or otherwise, arising out of or in connection with my participation in the Adventure Activities:\n1. HA Corporation Private Limited (Devka Adventure Zone)\n2. Tourism Department, Daman\n3. Their Directors, Managers, Government Officers, and employees\n4. All instructors, operators, ground staff, support staff, and security personnel",
                textAlign: pw.TextAlign.justify,
                style: const pw.TextStyle(fontSize: 8.5)),
            pw.Text(
                "This release includes claims relating to personal injury, bodily injury, death, and/or property damage, including those arising from the acts, omissions, or negligence of the Released Parties, to the extent permitted by law.",
                textAlign: pw.TextAlign.justify,
                style: const pw.TextStyle(fontSize: 8.5)),
            pw.SizedBox(height: 8),

            pw.Text("C. COVENANT NOT TO SUE",
                style:
                    pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
            pw.Text(
                "I agree that I shall not initiate, maintain, or assist any claim, complaint, or legal proceeding against any of the Released Parties for any injury, death, loss, or damage sustained by me as a result of participation in the Adventure Activities.",
                textAlign: pw.TextAlign.justify,
                style: const pw.TextStyle(fontSize: 8.5)),
            pw.Text(
                "I further acknowledge that no insurance coverage is provided by the Released Parties for participants.",
                textAlign: pw.TextAlign.justify,
                style: const pw.TextStyle(fontSize: 8.5)),
            pw.SizedBox(height: 8),

            pw.Text("D. ASSUMPTION OF RISK",
                style:
                    pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
            pw.Text(
                "I voluntarily, knowingly, and expressly assume all known and unknown risks associated with the Adventure Activities, including risks arising from equipment, environmental conditions, human error, or the acts or omissions of the Released Parties.",
                textAlign: pw.TextAlign.justify,
                style: const pw.TextStyle(fontSize: 8.5)),
            pw.SizedBox(height: 8),

            pw.Text("E. GOVERNING LAW AND JURISDICTION",
                style:
                    pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
            pw.Text(
                "This Bond shall be governed by and construed in accordance with the laws of India, and the courts situated in the State of Gujarat shall have exclusive jurisdiction over all matters arising out of or in connection with this Bond.",
                textAlign: pw.TextAlign.justify,
                style: const pw.TextStyle(fontSize: 8.5)),
            pw.SizedBox(height: 8),

            pw.Text("F. ACKNOWLEDGEMENT",
                style:
                    pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
            pw.Text(
                "I confirm that I have carefully read and fully understood the contents of this Indemnity, Waiver and Assumption of Risk Bond, and I am signing the same voluntarily, with full knowledge of its legal effect and consequences.",
                textAlign: pw.TextAlign.justify,
                style: const pw.TextStyle(fontSize: 8.5)),

            pw.SizedBox(height: 20),
            pw.Divider(thickness: 0.5),
            pw.SizedBox(height: 5),

            // SIGNATURE & PHOTO SECTION (BLANK)
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text("Place: Daman",
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold, fontSize: 9)),
                    pw.SizedBox(height: 5),
                    pw.Text("Date: ______/______/20____",
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold, fontSize: 9)),
                    pw.SizedBox(height: 15),
                    pw.Text("Participant Name: ______________________________",
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold, fontSize: 9)),
                    pw.SizedBox(height: 5),
                    pw.Text("Guardian Name (If Minor): _______________________",
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold, fontSize: 9)),
                  ],
                ),
                // Blank Photo Box
                pw.Container(
                  height: 75,
                  width: 75,
                  alignment: pw.Alignment.center,
                  decoration: pw.BoxDecoration(
                      border:
                          pw.Border.all(color: PdfColors.black, width: 0.5)),
                  child: pw.Text("Affix\nPhoto\nHere",
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(color: PdfColors.grey, fontSize: 8)),
                ),
                // Blank Signature Line
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.SizedBox(
                        height: 40,
                        width: 140), // Empty space for physical signature
                    pw.Container(width: 140, height: 1, color: PdfColors.black),
                    pw.SizedBox(height: 3),
                    pw.Text("Signature (Guardian if Minor)",
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold, fontSize: 9)),
                  ],
                )
              ],
            )
          ];
        },
      ),
    );

    final bytes = await pdf.save();
    await Printing.sharePdf(bytes: bytes, filename: 'Blank_Waiver_Form.pdf');
  }

  // =========================================================
  // 2B. WAIVER DOWNLOADER (For the "DOWNLOAD FORM" Button)
  // =========================================================
  static Future<void> generateWaiverPdf(Map<String, dynamic> booking) async {
    final bytes = await generateWaiverPdfBytes(booking);
    final bookingRef = booking['bookingRef'] ?? "N/A";
    await Printing.sharePdf(bytes: bytes, filename: 'Waiver_$bookingRef.pdf');
  }
}
